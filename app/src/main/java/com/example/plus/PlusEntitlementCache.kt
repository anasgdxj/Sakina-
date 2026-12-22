package com.example.plus

import android.content.Context
import org.json.JSONObject

/**
 * Remembers the last server-verified Plus status so a paying user is not locked out on a plane or
 * during a short outage. The server stays the only authority: the cache is bound to the account,
 * respects the real expiry date, and stops being honoured after [GRACE_MS] without re-verification.
 */
class PlusEntitlementCache(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("sakeenah_plus_entitlement", Context.MODE_PRIVATE)

    data class Entitlement(
        val uid: String,
        val isPlus: Boolean,
        val planCode: String,
        val expiresAtMs: Long?,
        val verifiedAtMs: Long
    )

    fun save(uid: String, membership: JSONObject?, nowMs: Long = System.currentTimeMillis()) {
        val isPlus = membership?.optBoolean("isPlus", false) == true
        val expires = membership?.optString("expiresAt", "").orEmpty()
        prefs.edit()
            .putString("uid", uid)
            .putBoolean("isPlus", isPlus)
            .putString("planCode", membership?.optString("planCode", "free") ?: "free")
            .putLong("expiresAtMs", parseIso(expires) ?: -1L)
            .putLong("verifiedAtMs", nowMs)
            .apply()
    }

    fun load(): Entitlement? {
        val uid = prefs.getString("uid", null) ?: return null
        val expires = prefs.getLong("expiresAtMs", -1L)
        return Entitlement(
            uid = uid,
            isPlus = prefs.getBoolean("isPlus", false),
            planCode = prefs.getString("planCode", "free") ?: "free",
            expiresAtMs = if (expires > 0) expires else null,
            verifiedAtMs = prefs.getLong("verifiedAtMs", 0L)
        )
    }

    fun clear() = prefs.edit().clear().apply()

    companion object {
        const val GRACE_MS = 7L * 24 * 60 * 60 * 1000

        /** True when [cached] may still unlock Plus for [uid] without contacting the server. */
        fun isHonoured(cached: Entitlement?, uid: String?, nowMs: Long = System.currentTimeMillis()): Boolean {
            if (cached == null || uid == null || !cached.isPlus || cached.uid != uid) return false
            if (nowMs - cached.verifiedAtMs > GRACE_MS || cached.verifiedAtMs > nowMs + 5 * 60_000) return false
            val expires = cached.expiresAtMs
            return expires == null || expires > nowMs
        }

        fun parseIso(value: String): Long? {
            if (value.isBlank()) return null
            // java.time is unavailable below API 26 (minSdk is 24), so parse ISO-8601 manually.
            val patterns = listOf("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", "yyyy-MM-dd'T'HH:mm:ss'Z'")
            for (pattern in patterns) {
                val format = java.text.SimpleDateFormat(pattern, java.util.Locale.US).apply {
                    timeZone = java.util.TimeZone.getTimeZone("UTC")
                    isLenient = false
                }
                val parsed = runCatching { format.parse(value)?.time }.getOrNull()
                if (parsed != null) return parsed
            }
            return null
        }
    }
}
