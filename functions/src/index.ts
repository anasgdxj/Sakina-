import { initializeApp } from "firebase-admin/app";
import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { defineSecret, defineString } from "firebase-functions/params";
import { HttpsError, onCall, onRequest } from "firebase-functions/v2/https";
import { logger } from "firebase-functions";
import { randomUUID } from "node:crypto";

import DodoPayments from "dodopayments";

const app = initializeApp();

const db = getFirestore(
  app,
  "ai-studio-android-ce328597-4459-4147-becc-83c43e6d3e8a"
);

const dodoApiKey = defineSecret("DODO_PAYMENTS_API_KEY");
const dodoWebhookKey = defineSecret("DODO_PAYMENTS_WEBHOOK_KEY");
const dodoEnvironment = defineString("DODO_ENVIRONMENT", { default: "test_mode" });
const monthlyProductId = defineString("DODO_MONTHLY_PRODUCT_ID");
const yearlyProductId = defineString("DODO_YEARLY_PRODUCT_ID");
const lifetimeProductId = defineString("DODO_LIFETIME_PRODUCT_ID");
const returnUrl = defineString("DODO_RETURN_URL", {
  default: "https://sakina-site-36x.pages.dev/pricing?checkout=return",
});

type PlanId = "monthly" | "yearly" | "lifetime";

const planConfig: Record<PlanId, { product: () => string; label: string }> = {
  monthly: { product: () => monthlyProductId.value(), label: "Sakina Plus Monthly" },
  yearly: { product: () => yearlyProductId.value(), label: "Sakina Plus Yearly" },
  lifetime: { product: () => lifetimeProductId.value(), label: "Sakina Plus Lifetime" },
};

function getDodo(withWebhook = false): DodoPayments {
  const environment = dodoEnvironment.value();
  if (environment !== "test_mode" && environment !== "live_mode") {
    throw new HttpsError("failed-precondition", "Dodo environment is not configured.");
  }

  return new DodoPayments({
    bearerToken: dodoApiKey.value(),
    ...(withWebhook ? { webhookKey: dodoWebhookKey.value() } : {}),
    environment,
  });
}

function requirePlan(value: unknown): PlanId {
  if (value === "monthly" || value === "yearly" || value === "lifetime") return value;
  throw new HttpsError("invalid-argument", "Choose a valid Sakina Plus plan.");
}

function parseDate(value: unknown): Timestamp | null {
  if (typeof value !== "string" && typeof value !== "number") return null;
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? null : Timestamp.fromDate(date);
}

function asRecord(value: unknown): Record<string, any> {
  return value !== null && typeof value === "object" ? value as Record<string, any> : {};
}

export const createSakinaCheckout = onCall(
  { secrets: [dodoApiKey], cors: true, maxInstances: 10 },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in before purchasing Sakina Plus.");
    }

    const uid = request.auth.uid;
    const plan = requirePlan(asRecord(request.data).plan);
    const productId = planConfig[plan].product();

    if (!productId) {
      throw new HttpsError(
        "failed-precondition",
        "Sakina Plus products have not been configured in the payment dashboard yet."
      );
    }

    const email = typeof request.auth.token.email === "string" ? request.auth.token.email : "";
    if (!email) {
      throw new HttpsError("failed-precondition", "Your account needs an email address before checkout.");
    }

    const userRef = db.collection("users").doc(uid);
    const entitlementRef = userRef.collection("entitlement").doc("current");
    const lockRef = userRef.collection("billingPending").doc("checkout_lock");
    const requestId = randomUUID();
    const now = Date.now();
    const lockExpiry = Timestamp.fromMillis(now + 10 * 60 * 1000);

    try {
      await db.runTransaction(async (transaction) => {
        const [entitlementSnapshot, lockSnapshot] = await Promise.all([
          transaction.get(entitlementRef),
          transaction.get(lockRef),
        ]);

        const entitlement = entitlementSnapshot.data() ?? {};
        const expiresAt = entitlement.expiresAt instanceof Timestamp
          ? entitlement.expiresAt.toMillis()
          : null;
        const isLifetimeActive = entitlement.plan === "lifetime" && entitlement.status === "active";
        const isCurrentSubscription = entitlement.status === "active" && (
          expiresAt === null
            ? typeof entitlement.subscriptionId === "string" && entitlement.subscriptionId.length > 0
            : expiresAt > now
        );
        const isPastDueWithinGrace = entitlement.status === "past_due" &&
          expiresAt !== null && expiresAt > now;

        if (isLifetimeActive || isCurrentSubscription || isPastDueWithinGrace) {
          throw new HttpsError(
            "failed-precondition",
            "Sakina Plus is already active on this account. Manage the current membership instead of purchasing again."
          );
        }

        const lock = lockSnapshot.data() ?? {};
        const activeLockExpiry = lock.expiresAt instanceof Timestamp
          ? lock.expiresAt.toMillis()
          : 0;
        if (lockSnapshot.exists && activeLockExpiry > now) {
          throw new HttpsError(
            "resource-exhausted",
            "A checkout is already being prepared for this account. Please wait a moment and try again."
          );
        }

        transaction.set(lockRef, {
          requestId,
          state: "creating",
          createdAt: Timestamp.now(),
          expiresAt: lockExpiry,
        });
      });

      const dodo = getDodo();
      const session = await dodo.checkoutSessions.create({
        product_cart: [{ product_id: productId, quantity: 1 }],
        customer: {
          email,
          ...(typeof request.auth.token.name === "string" ? { name: request.auth.token.name } : {}),
        },
        metadata: {
          firebase_uid: uid,
          sakina_plan: plan,
          app: "sakina_android",
        },
        return_url: returnUrl.value(),
      });

      if (!session.checkout_url) {
        throw new Error("Dodo did not return a hosted checkout URL.");
      }

      await db.runTransaction(async (transaction) => {
        const lockSnapshot = await transaction.get(lockRef);
        if (!lockSnapshot.exists || lockSnapshot.data()?.requestId !== requestId) {
          throw new HttpsError("aborted", "Checkout reservation expired. Please start again.");
        }

        transaction.set(userRef.collection("billingPending").doc(session.session_id), {
          provider: "dodo",
          sessionId: session.session_id,
          plan,
          productId,
          state: "created",
          createdAt: Timestamp.now(),
        });
        transaction.set(lockRef, {
          sessionId: session.session_id,
          state: "created",
          expiresAt: lockExpiry,
          updatedAt: Timestamp.now(),
        }, { merge: true });
      });

      return { checkoutUrl: session.checkout_url, sessionId: session.session_id };
    } catch (error) {
      try {
        await db.runTransaction(async (transaction) => {
          const lockSnapshot = await transaction.get(lockRef);
          if (lockSnapshot.exists && lockSnapshot.data()?.requestId === requestId) {
            transaction.delete(lockRef);
          }
        });
      } catch (cleanupError) {
        logger.warn("Failed to release Sakina checkout reservation", { uid, requestId, cleanupError });
      }

      logger.error("Failed to create Sakina checkout session", { uid, plan, error });
      if (error instanceof HttpsError) throw error;
      throw new HttpsError("internal", "Unable to start checkout. Please try again later.");
    }
  }
);

export const createSakinaCustomerPortal = onCall(
  { secrets: [dodoApiKey], cors: true, maxInstances: 10 },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to manage your Sakina Plus membership.");
    }

    const snapshot = await db.collection("users").doc(request.auth.uid)
      .collection("entitlement").doc("current").get();
    const customerId = snapshot.data()?.customerId;

    if (typeof customerId !== "string" || !customerId.startsWith("cus_")) {
      throw new HttpsError("failed-precondition", "No Dodo customer profile is linked to this account yet.");
    }

    try {
      const session = await getDodo().customers.customerPortal.create(customerId, {
        return_url: returnUrl.value(),
      });
      if (!session.link) {
        throw new Error("Dodo did not return a customer portal link.");
      }
      return { portalUrl: session.link };
    } catch (error) {
      logger.error("Failed to create Sakina customer portal session", { uid: request.auth.uid, error });
      throw new HttpsError("internal", "Unable to open membership management right now.");
    }
  }
);

export const getSakinaEntitlement = onCall(
  { cors: true, maxInstances: 20 },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in to view your membership.");
    }

    const snapshot = await db.collection("users").doc(request.auth.uid)
      .collection("entitlement").doc("current").get();

    if (!snapshot.exists) {
      return { isPremium: false, plan: null, status: "free", expiresAt: null };
    }

    const data = snapshot.data() ?? {};
    const expiresAt = data.expiresAt instanceof Timestamp ? data.expiresAt.toMillis() : null;
    const lifetime = data.plan === "lifetime" && data.status === "active";
    const inTerm = expiresAt !== null && expiresAt > Date.now();
    const eligibleStatus = data.status === "active" || data.status === "past_due";
    const isPremium = lifetime || (eligibleStatus && inTerm);

    return {
      isPremium,
      plan: typeof data.plan === "string" ? data.plan : null,
      status: typeof data.status === "string" ? data.status : "free",
      expiresAt,
      cancelAtPeriodEnd: data.cancelAtPeriodEnd === true,
      canManage: typeof data.customerId === "string" && data.customerId.startsWith("cus_"),
    };
  }
);

export const dodoPaymentsWebhook = onRequest(
  { secrets: [dodoApiKey, dodoWebhookKey], maxInstances: 20 },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "method_not_allowed" });
      return;
    }

    const headers = {
      "webhook-id": String(req.header("webhook-id") ?? ""),
      "webhook-signature": String(req.header("webhook-signature") ?? ""),
      "webhook-timestamp": String(req.header("webhook-timestamp") ?? ""),
    };

    let event: any;
    try {
      const rawBody = req.rawBody?.toString("utf8") ?? "";
      if (!rawBody || !headers["webhook-id"] || !headers["webhook-signature"] || !headers["webhook-timestamp"]) {
        res.status(400).json({ error: "missing_webhook_payload_or_signature" });
        return;
      }
      event = await getDodo(true).webhooks.unwrap(rawBody, { headers });
    } catch (error) {
      logger.warn("Rejected Dodo webhook signature", { error });
      res.status(401).json({ error: "invalid_signature" });
      return;
    }

    const eventId = String(event.id ?? event.event_id ?? headers["webhook-id"]);
    const eventType = String(event.type ?? "");
    const data = asRecord(event.data);
    const eventRef = db.collection("dodoWebhookEvents").doc(eventId);

    if (eventType === "refund.succeeded") {
      const customerId = asRecord(data.customer).customer_id;
      const isPartialRefund = data.is_partial === true;
      try {
        const matchingEntitlements = typeof customerId === "string"
          ? await db.collectionGroup("entitlement").where("customerId", "==", customerId).get()
          : null;
        const lifetimeEntitlements = matchingEntitlements?.docs.filter(
          (snapshot) => snapshot.data().plan === "lifetime"
        ) ?? [];

        await db.runTransaction(async (transaction) => {
          const alreadyProcessed = await transaction.get(eventRef);
          if (alreadyProcessed.exists) return;

          const currentSnapshots = await Promise.all(
            lifetimeEntitlements.map((snapshot) => transaction.get(snapshot.ref))
          );

          if (!isPartialRefund) {
            currentSnapshots.forEach((snapshot) => {
              if (snapshot.exists) {
                transaction.set(snapshot.ref, {
                  status: "inactive",
                  isLifetime: false,
                  cancelAtPeriodEnd: false,
                  updatedAt: Timestamp.now(),
                  inactiveReason: "refund.succeeded",
                }, { merge: true });
              }
            });
          }

          transaction.create(eventRef, {
            eventId,
            eventType,
            customerId: typeof customerId === "string" ? customerId : null,
            isPartialRefund,
            processedAt: Timestamp.now(),
          });
        });

        res.status(200).json({ received: true });
      } catch (error) {
        logger.error("Failed to process Dodo refund webhook", { eventId, error });
        res.status(500).json({ error: "refund_webhook_processing_failed" });
      }
      return;
    }

    const metadata = asRecord(data.metadata ?? data.checkout_session?.metadata);
    const uid = typeof metadata.firebase_uid === "string" ? metadata.firebase_uid : "";
    const productCart = Array.isArray(data.product_cart) ? data.product_cart : [];
    const oneTimeProductId = asRecord(productCart[0]).product_id;
    const productId = String(data.product_id ?? oneTimeProductId ?? "");
    const planFromProduct = Object.entries(planConfig).find(([, config]) => config.product() === productId)?.[0] as PlanId | undefined;
    const planValue = metadata.sakina_plan;
    const metadataPlan = planValue === "monthly" || planValue === "yearly" || planValue === "lifetime"
      ? planValue as PlanId
      : null;
    const plan = planFromProduct && (!metadataPlan || metadataPlan === planFromProduct)
      ? planFromProduct
      : null;

    if (!uid || !plan || !productId) {
      logger.warn("Dodo event has no valid Sakina account metadata", { eventId, eventType });
      res.status(200).json({ received: true, ignored: true });
      return;
    }

    const entitlementRef = db.collection("users").doc(uid).collection("entitlement").doc("current");

    try {
      await db.runTransaction(async (transaction) => {
        const alreadyProcessed = await transaction.get(eventRef);
        if (alreadyProcessed.exists) return;

        const current = await transaction.get(entitlementRef);
        const currentData = current.data() ?? {};
        const subscriptionId = String(data.subscription_id ?? data.id ?? "");
        const periodEnd = parseDate(
          data.next_billing_date ?? data.current_period_end ?? data.expires_at ?? data.renewal_date
        );

        if (eventType === "payment.succeeded" && plan === "lifetime") {
          transaction.set(entitlementRef, {
            provider: "dodo",
            plan: "lifetime",
            status: "active",
            isLifetime: true,
            cancelAtPeriodEnd: false,
            productId,
            paymentId: data.payment_id ?? data.id ?? null,
            customerId: asRecord(data.customer).customer_id ?? currentData.customerId ?? null,
            updatedAt: Timestamp.now(),
            activatedAt: currentData.activatedAt ?? Timestamp.now(),
          }, { merge: true });
        } else if (
          eventType === "subscription.active" ||
          eventType === "subscription.renewed" ||
          eventType === "subscription.plan_changed" ||
          eventType === "subscription.reactivated" ||
          eventType === "subscription.unpaused"
        ) {
          transaction.set(entitlementRef, {
            provider: "dodo",
            plan,
            status: "active",
            isLifetime: false,
            cancelAtPeriodEnd: false,
            subscriptionId,
            customerId: asRecord(data.customer).customer_id ?? currentData.customerId ?? null,
            productId: data.product_id ?? null,
            expiresAt: periodEnd ?? currentData.expiresAt ?? null,
            updatedAt: Timestamp.now(),
            activatedAt: currentData.activatedAt ?? Timestamp.now(),
          }, { merge: true });
        } else if (eventType === "subscription.updated") {
          const remoteStatus = String(data.status ?? "active");
          const updatedPeriodEnd = remoteStatus === "past_due"
            ? parseDate(data.past_due_ends_at)
            : periodEnd;
          const cancellationEnd = remoteStatus === "cancelled"
            ? updatedPeriodEnd ?? (currentData.expiresAt instanceof Timestamp ? currentData.expiresAt : null)
            : updatedPeriodEnd;
          const scheduledCancellation = data.cancel_at_next_billing_date === true;
          const cancellationStillPaid = cancellationEnd !== null && cancellationEnd.toMillis() > Date.now();
          const updatedStatus = remoteStatus === "past_due"
            ? "past_due"
            : remoteStatus === "active"
              ? "active"
              : remoteStatus === "cancelled" && cancellationStillPaid
                ? "active"
                : "inactive";
          transaction.set(entitlementRef, {
            status: updatedStatus,
            cancelAtPeriodEnd: scheduledCancellation || (remoteStatus === "cancelled" && cancellationStillPaid),
            expiresAt: cancellationEnd ?? currentData.expiresAt ?? null,
            subscriptionId,
            customerId: asRecord(data.customer).customer_id ?? currentData.customerId ?? null,
            productId: data.product_id ?? currentData.productId ?? null,
            updatedAt: Timestamp.now(),
            inactiveReason: updatedStatus === "inactive" ? remoteStatus : null,
          }, { merge: true });
        } else if (eventType === "subscription.cancelled") {
          const accessUntil = parseDate(data.expires_at ?? data.next_billing_date) ??
            (currentData.expiresAt instanceof Timestamp ? currentData.expiresAt : null);
          const accessStillPaid = accessUntil !== null && accessUntil.toMillis() > Date.now();
          transaction.set(entitlementRef, {
            status: accessStillPaid ? "active" : "cancelled",
            cancelAtPeriodEnd: accessStillPaid,
            expiresAt: accessUntil,
            cancelledAt: Timestamp.now(),
            updatedAt: Timestamp.now(),
          }, { merge: true });
        } else if (eventType === "subscription.past_due") {
          const graceEnd = parseDate(data.past_due_ends_at);
          transaction.set(entitlementRef, {
            status: "past_due",
            expiresAt: graceEnd ?? currentData.expiresAt ?? null,
            cancelAtPeriodEnd: false,
            updatedAt: Timestamp.now(),
            inactiveReason: null,
          }, { merge: true });
        } else if (
          eventType === "subscription.expired" ||
          eventType === "subscription.failed" ||
          eventType === "subscription.on_hold" ||
          eventType === "subscription.paused"
        ) {
          transaction.set(entitlementRef, {
            status: "inactive",
            cancelAtPeriodEnd: false,
            updatedAt: Timestamp.now(),
            inactiveReason: eventType,
          }, { merge: true });
        }

        transaction.create(eventRef, {
          eventId,
          eventType,
          firebaseUid: uid,
          processedAt: Timestamp.now(),
        });
      });

      res.status(200).json({ received: true });
    } catch (error) {
      logger.error("Failed to process Dodo webhook", { eventId, eventType, error });
      res.status(500).json({ error: "webhook_processing_failed" });
    }
  }
);
