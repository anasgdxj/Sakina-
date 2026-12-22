package com.example.plus

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import com.android.billingclient.api.acknowledgePurchase
import com.android.billingclient.api.queryProductDetails
import com.android.billingclient.api.queryPurchasesAsync
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

/** A Google Play product the backend maps to a Sakeenah Plus plan. */
data class PlayProduct(val planCode: String, val productId: String, val isSubscription: Boolean, val basePlanId: String?)

sealed class PlayPurchaseOutcome {
    data class Purchased(val planCode: String, val purchase: Purchase) : PlayPurchaseOutcome()
    object Pending : PlayPurchaseOutcome()
    object Cancelled : PlayPurchaseOutcome()
    data class Failed(val code: String, val message: String) : PlayPurchaseOutcome()
}

/** Thin, testable wrapper around Play Billing. All verification/entitlement decisions stay on the server. */
class PlusBillingManager(context: Context) {
    private var purchaseWaiter: CompletableDeferred<Pair<BillingResult, List<Purchase>?>>? = null

    private val listener = PurchasesUpdatedListener { result, purchases ->
        purchaseWaiter?.complete(result to purchases)
    }

    private val client: BillingClient = BillingClient.newBuilder(context.applicationContext)
        .setListener(listener)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()

    private suspend fun ensureReady(): Boolean {
        if (client.isReady) return true
        val connected = withTimeoutOrNull(10_000) {
            suspendCancellableCoroutine { cont ->
                client.startConnection(object : com.android.billingclient.api.BillingClientStateListener {
                    override fun onBillingSetupFinished(result: BillingResult) {
                        if (cont.isActive) cont.resume(result.responseCode == BillingClient.BillingResponseCode.OK)
                    }

                    override fun onBillingServiceDisconnected() = Unit
                })
            }
        }
        return connected == true && client.isReady
    }

    /** Localised store prices (e.g. "$2.99" or "₺99,99") keyed by plan code. */
    suspend fun queryPrices(products: List<PlayProduct>): Map<String, String> {
        if (!ensureReady()) return emptyMap()
        val prices = mutableMapOf<String, String>()
        for (isSubs in listOf(true, false)) {
            val group = products.filter { it.isSubscription == isSubs }
            if (group.isEmpty()) continue
            val params = QueryProductDetailsParams.newBuilder().setProductList(
                group.map {
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(it.productId)
                        .setProductType(if (isSubs) BillingClient.ProductType.SUBS else BillingClient.ProductType.INAPP)
                        .build()
                }
            ).build()
            val details = client.queryProductDetails(params).productDetailsList.orEmpty()
            for (detail in details) {
                val product = group.firstOrNull { it.productId == detail.productId } ?: continue
                priceOf(detail, product)?.let { prices[product.planCode] = it }
            }
        }
        return prices
    }

    private fun offerFor(detail: ProductDetails, product: PlayProduct): ProductDetails.SubscriptionOfferDetails? {
        val offers = detail.subscriptionOfferDetails.orEmpty()
        return offers.firstOrNull { it.basePlanId == product.basePlanId } ?: offers.firstOrNull()
    }

    private fun priceOf(detail: ProductDetails, product: PlayProduct): String? =
        if (product.isSubscription) {
            offerFor(detail, product)?.pricingPhases?.pricingPhaseList?.lastOrNull()?.formattedPrice
        } else {
            detail.oneTimePurchaseOfferDetails?.formattedPrice
        }

    suspend fun purchase(activity: Activity, product: PlayProduct, obfuscatedAccountId: String): PlayPurchaseOutcome {
        if (!ensureReady()) return PlayPurchaseOutcome.Failed("PLAY_UNAVAILABLE", "Google Play is not available on this device.")
        val type = if (product.isSubscription) BillingClient.ProductType.SUBS else BillingClient.ProductType.INAPP
        val query = QueryProductDetailsParams.newBuilder().setProductList(
            listOf(QueryProductDetailsParams.Product.newBuilder().setProductId(product.productId).setProductType(type).build())
        ).build()
        val detail = client.queryProductDetails(query).productDetailsList?.firstOrNull()
            ?: return PlayPurchaseOutcome.Failed("PRODUCT_NOT_FOUND", "This plan is not available on Google Play yet.")

        val paramsBuilder = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(detail)
        if (product.isSubscription) {
            val offer = offerFor(detail, product)
                ?: return PlayPurchaseOutcome.Failed("PRODUCT_NOT_FOUND", "This subscription has no active offer.")
            paramsBuilder.setOfferToken(offer.offerToken)
        }
        val flow = BillingFlowParams.newBuilder()
            .setProductDetailsParamsList(listOf(paramsBuilder.build()))
            .setObfuscatedAccountId(obfuscatedAccountId)
            .build()

        val waiter = CompletableDeferred<Pair<BillingResult, List<Purchase>?>>()
        purchaseWaiter = waiter
        val launch = client.launchBillingFlow(activity, flow)
        if (launch.responseCode != BillingClient.BillingResponseCode.OK) {
            purchaseWaiter = null
            return PlayPurchaseOutcome.Failed("PLAY_LAUNCH_FAILED", launch.debugMessage.ifBlank { "Could not open Google Play." })
        }
        val (result, purchases) = waiter.await()
        purchaseWaiter = null
        return when (result.responseCode) {
            BillingClient.BillingResponseCode.OK -> {
                val purchase = purchases?.firstOrNull { it.products.contains(product.productId) }
                when {
                    purchase == null -> PlayPurchaseOutcome.Failed("NO_PURCHASE", "Google Play returned no purchase.")
                    purchase.purchaseState == Purchase.PurchaseState.PENDING -> PlayPurchaseOutcome.Pending
                    purchase.purchaseState == Purchase.PurchaseState.PURCHASED -> PlayPurchaseOutcome.Purchased(product.planCode, purchase)
                    else -> PlayPurchaseOutcome.Failed("UNSPECIFIED_STATE", "The purchase is not complete.")
                }
            }
            BillingClient.BillingResponseCode.USER_CANCELED -> PlayPurchaseOutcome.Cancelled
            BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> PlayPurchaseOutcome.Failed("ALREADY_OWNED", "You already own this plan. Use Restore purchases.")
            else -> PlayPurchaseOutcome.Failed("PLAY_ERROR_${result.responseCode}", result.debugMessage.ifBlank { "Google Play could not complete the purchase." })
        }
    }

    /** Purchases currently owned by the signed-in Google Play account, mapped to plan codes. */
    suspend fun ownedPurchases(products: List<PlayProduct>): List<Pair<PlayProduct, Purchase>> {
        if (!ensureReady()) return emptyList()
        val owned = mutableListOf<Pair<PlayProduct, Purchase>>()
        for (type in listOf(BillingClient.ProductType.SUBS, BillingClient.ProductType.INAPP)) {
            val result = client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(type).build())
            if (result.billingResult.responseCode != BillingClient.BillingResponseCode.OK) continue
            for (purchase in result.purchasesList) {
                if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED) continue
                val product = products.firstOrNull { purchase.products.contains(it.productId) } ?: continue
                owned += product to purchase
            }
        }
        return owned
    }

    /** Must be called only after the server verified the purchase; unacknowledged purchases are auto-refunded after 3 days. */
    suspend fun acknowledge(purchase: Purchase): Boolean {
        if (purchase.isAcknowledged) return true
        if (!ensureReady()) return false
        val result = client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(purchase.purchaseToken).build())
        return result.responseCode == BillingClient.BillingResponseCode.OK
    }

    fun close() {
        if (client.isReady) client.endConnection()
    }
}
