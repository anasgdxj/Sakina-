package com.example.plus

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import com.google.firebase.Firebase
import com.google.firebase.auth.auth
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.security.MessageDigest

/** Error that carries a stable code the Flutter layer maps to a localised message. */
class PlusException(val code: String, message: String) : Exception(message)

/**
 * Orchestrates Sakeenah Plus: server-verified membership (with a bounded offline grace period),
 * Google Play Billing, hosted checkout, activation codes and manual-transfer requests.
 * Every grant is decided by the backend; the client never unlocks Plus from a purchase on its own.
 */
class PlusService(private val context: Context) {
    private val cache = PlusEntitlementCache(context)
    private val billing by lazy { PlusBillingManager(context) }

    /** True when the app was installed by Google Play (policy: only Play Billing may be offered there). */
    fun isPlayInstall(): Boolean = installerPackage(context) == "com.android.vending"

    private suspend fun idToken(): String? =
        runCatching { Firebase.auth.currentUser?.getIdToken(false)?.await()?.token }.getOrNull()

    private fun requireSignedIn(): String =
        Firebase.auth.currentUser?.uid ?: throw PlusException("SIGN_IN_REQUIRED", "Sign in with Google to use Sakeenah Plus.")

    /** Whether Plus features are unlocked right now (server-verified, or cached within the grace window). */
    suspend fun isPlusActive(): Boolean {
        val uid = Firebase.auth.currentUser?.uid ?: return false
        val token = idToken()
        if (!token.isNullOrBlank()) {
            val live = runCatching { withContext(Dispatchers.IO) { PlusApi.get("/api/membership/me", token) } }.getOrNull()
            if (live != null && live.ok) {
                cache.save(uid, live.json.optJSONObject("membership"))
                return live.json.optJSONObject("membership")?.optBoolean("isPlus", false) == true
            }
            if (live != null && live.status in 400..499) { // server answered: not entitled
                return false
            }
        }
        return PlusEntitlementCache.isHonoured(cache.load(), uid)
    }

    suspend fun overview(): Map<String, Any?> {
        val plans = withContext(Dispatchers.IO) { PlusApi.get("/api/plans", null) }
        val user = Firebase.auth.currentUser
        val token = if (user != null) idToken() else null
        var membership: JSONObject? = null // full /api/membership/me document: {membership, entitlements, ...}
        var fromCache = false
        var membershipError: String? = null
        if (user != null && !token.isNullOrBlank()) {
            val live = runCatching { withContext(Dispatchers.IO) { PlusApi.get("/api/membership/me", token) } }
            val res = live.getOrNull()
            if (res != null && res.ok) {
                membership = res.json
                cache.save(user.uid, res.json.optJSONObject("membership"))
            } else {
                membershipError = res?.message ?: live.exceptionOrNull()?.localizedMessage ?: "offline"
                val cached = cache.load()
                if (res == null && PlusEntitlementCache.isHonoured(cached, user.uid) && cached != null) {
                    fromCache = true
                    val iso = java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", java.util.Locale.US)
                        .apply { timeZone = java.util.TimeZone.getTimeZone("UTC") }
                    val inner = JSONObject()
                        .put("planCode", cached.planCode)
                        .put("isPlus", true)
                        .put("effectiveStatus", "active")
                        .put("expiresAt", cached.expiresAtMs?.let { iso.format(java.util.Date(it)) } ?: JSONObject.NULL)
                    membership = JSONObject().put("membership", inner)
                }
            }
        }
        val play = isPlayInstall()
        val prices = if (play && plans.ok) {
            runCatching { billing.queryPrices(playProducts(plans.json)) }.getOrDefault(emptyMap())
        } else emptyMap()
        return mapOf(
            "plansJson" to if (plans.ok) plans.json.toString() else null,
            "plansError" to if (plans.ok) null else plans.message,
            "membershipJson" to membership?.toString(),
            "membershipError" to membershipError,
            "membershipFromCache" to fromCache,
            "signedIn" to (user != null),
            "installSource" to if (play) "play" else "external",
            "playPrices" to prices
        )
    }

    private fun playProducts(plansJson: JSONObject): List<PlayProduct> {
        val methods = plansJson.optJSONArray("paymentMethods") ?: return emptyList()
        for (i in 0 until methods.length()) {
            val method = methods.optJSONObject(i) ?: continue
            if (method.optString("id") != "play_billing" || !method.optBoolean("enabled", false)) continue
            val products = method.optJSONObject("products") ?: return emptyList()
            return products.keys().asSequence().mapNotNull { plan ->
                val p = products.optJSONObject(plan) ?: return@mapNotNull null
                val productId = p.optString("productId")
                if (productId.isBlank()) return@mapNotNull null
                PlayProduct(plan, productId, p.optString("type") == "subs", p.optString("basePlanId").ifBlank { null })
            }.toList()
        }
        return emptyList()
    }

    private suspend fun loadProducts(): List<PlayProduct> {
        val plans = withContext(Dispatchers.IO) { PlusApi.get("/api/plans", null) }
        if (!plans.ok) throw PlusException("NETWORK", plans.message)
        return playProducts(plans.json)
    }

    suspend fun purchasePlay(activity: Activity, planCode: String): Map<String, Any?> {
        if (!isPlayInstall()) throw PlusException("NOT_PLAY_INSTALL", "Google Play purchases are only available in the Play Store build.")
        val uid = requireSignedIn()
        val product = loadProducts().firstOrNull { it.planCode == planCode }
            ?: throw PlusException("PLAY_BILLING_DISABLED", "Google Play purchases are not available yet.")
        return when (val outcome = billing.purchase(activity, product, sha256(uid))) {
            is PlayPurchaseOutcome.Purchased -> verifyAndAcknowledge(product.planCode, outcome.purchase)
            PlayPurchaseOutcome.Pending -> mapOf("status" to "pending")
            PlayPurchaseOutcome.Cancelled -> mapOf("status" to "cancelled")
            is PlayPurchaseOutcome.Failed -> throw PlusException(outcome.code, outcome.message)
        }
    }

    private suspend fun verifyAndAcknowledge(planCode: String, purchase: com.android.billingclient.api.Purchase): Map<String, Any?> {
        val token = idToken() ?: throw PlusException("SIGN_IN_REQUIRED", "Sign in with Google to use Sakeenah Plus.")
        val res = withContext(Dispatchers.IO) {
            PlusApi.post("/api/payments/play/verify", token, JSONObject().put("planCode", planCode).put("purchaseToken", purchase.purchaseToken))
        }
        if (!res.ok) throw PlusException(res.code.ifBlank { "VERIFY_FAILED" }, res.message)
        // Acknowledge only after the server accepted the purchase; otherwise Google refunds it automatically.
        if (res.json.optBoolean("acknowledge", true)) billing.acknowledge(purchase)
        Firebase.auth.currentUser?.uid?.let { cache.save(it, res.json.optJSONObject("membership")) }
        return mapOf("status" to "success", "membershipJson" to res.json.optJSONObject("membership")?.toString())
    }

    suspend fun restorePlay(): Map<String, Any?> {
        if (!isPlayInstall()) throw PlusException("NOT_PLAY_INSTALL", "Restore is only available in the Play Store build.")
        requireSignedIn()
        val owned = billing.ownedPurchases(loadProducts())
        if (owned.isEmpty()) return mapOf("status" to "nothing_to_restore")
        var last: Map<String, Any?>? = null
        var failure: PlusException? = null
        for ((product, purchase) in owned) {
            try {
                last = verifyAndAcknowledge(product.planCode, purchase)
            } catch (e: PlusException) {
                failure = e
            }
        }
        return last?.plus("status" to "restored") ?: throw (failure ?: PlusException("VERIFY_FAILED", "Could not restore."))
    }

    /** Creates a hosted checkout session and opens it in the browser. Never available in Play-installed builds. */
    suspend fun startHostedCheckout(activity: Activity, planCode: String, currency: String?): Map<String, Any?> {
        if (isPlayInstall()) throw PlusException("EXTERNAL_NOT_ALLOWED", "Use Google Play to subscribe in this build.")
        requireSignedIn()
        val token = idToken() ?: throw PlusException("SIGN_IN_REQUIRED", "Sign in with Google to use Sakeenah Plus.")
        val body = JSONObject().put("planCode", planCode)
        if (!currency.isNullOrBlank()) body.put("currency", currency)
        val res = withContext(Dispatchers.IO) { PlusApi.post("/api/payments/checkout", token, body) }
        if (!res.ok) throw PlusException(res.code.ifBlank { "CHECKOUT_FAILED" }, res.message)
        val url = res.json.optString("checkoutUrl")
        val uri = Uri.parse(url)
        if (uri.scheme != "https" || uri.host.isNullOrBlank()) throw PlusException("CHECKOUT_FAILED", "Invalid checkout address.")
        activity.startActivity(Intent(Intent.ACTION_VIEW, uri))
        return mapOf("status" to "opened")
    }

    suspend fun redeem(code: String): Map<String, Any?> {
        val token = idToken() ?: throw PlusException("SIGN_IN_REQUIRED", "Sign in with Google to use Sakeenah Plus.")
        val res = withContext(Dispatchers.IO) { PlusApi.post("/api/payments/redeem", token, JSONObject().put("code", code.trim())) }
        if (!res.ok) throw PlusException(res.code.ifBlank { "REDEEM_FAILED" }, res.message)
        Firebase.auth.currentUser?.uid?.let { cache.save(it, res.json.optJSONObject("membership")) }
        return mapOf("status" to "success", "membershipJson" to res.json.optJSONObject("membership")?.toString())
    }

    suspend fun manualRequest(optionId: String, planCode: String, reference: String, note: String): Map<String, Any?> {
        if (isPlayInstall()) throw PlusException("EXTERNAL_NOT_ALLOWED", "Use Google Play to subscribe in this build.")
        val token = idToken() ?: throw PlusException("SIGN_IN_REQUIRED", "Sign in with Google to use Sakeenah Plus.")
        val body = JSONObject().put("optionId", optionId).put("planCode", planCode).put("reference", reference).put("note", note)
        val res = withContext(Dispatchers.IO) { PlusApi.post("/api/payments/manual-request", token, body) }
        if (!res.ok) throw PlusException(res.code.ifBlank { "REQUEST_FAILED" }, res.message)
        return mapOf("status" to "submitted")
    }

    fun clearCache() = cache.clear()

    companion object {
        fun sha256(value: String): String =
            MessageDigest.getInstance("SHA-256").digest(value.toByteArray()).joinToString("") { "%02x".format(it) }

        @Suppress("DEPRECATION")
        fun installerPackage(context: Context): String? = try {
            if (Build.VERSION.SDK_INT >= 30) {
                context.packageManager.getInstallSourceInfo(context.packageName).installingPackageName
            } else {
                context.packageManager.getInstallerPackageName(context.packageName)
            }
        } catch (_: PackageManager.NameNotFoundException) {
            null
        }
    }
}
