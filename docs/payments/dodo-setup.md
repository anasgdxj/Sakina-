# Sakina Plus — Dodo Payments Setup

This integration is intentionally deployed in test mode first. No live charge is possible until the merchant account is approved and the live credentials and product IDs are configured.

## Product catalogue

Create exactly these three products in Dodo Payments:

| Product | Price | Billing |
| --- | ---: | --- |
| Sakina Plus Monthly | USD 2.99 | Recurring every month |
| Sakina Plus Yearly | USD 24.99 | Recurring every year |
| Sakina Plus Lifetime | USD 59.99 | One-time payment |

The product IDs are server-side Firebase Functions parameters. The Android app never sends a price or a Dodo product ID; it sends only the plan key (`monthly`, `yearly`, or `lifetime`). The server chooses the configured product ID and the webhook validates the returned product ID before changing membership.

## Firebase Functions configuration

Configure these parameters for the Sakina Firebase project:

- `DODO_ENVIRONMENT`: `test_mode` during integration testing; change to `live_mode` only after Dodo approval and live credentials are installed.
- `DODO_MONTHLY_PRODUCT_ID`: Dodo product ID for Sakina Plus Monthly.
- `DODO_YEARLY_PRODUCT_ID`: Dodo product ID for Sakina Plus Yearly.
- `DODO_LIFETIME_PRODUCT_ID`: Dodo product ID for Sakina Plus Lifetime.
- `DODO_RETURN_URL`: `https://sakina-site-36x.pages.dev/pricing?checkout=return`.

Store these as Firebase Functions secrets, never in Android resources or source code:

- `DODO_PAYMENTS_API_KEY`
- `DODO_PAYMENTS_WEBHOOK_KEY`

The Functions deployment runs the TypeScript build through the Firebase predeploy hook. Deploy both Functions and the Firestore rules; the entitlement rules deny all client-side writes.

## Dodo webhook

Register the deployed HTTPS function named `dodoPaymentsWebhook` in Dodo Developer → Webhooks. Enable these event types:

- `payment.succeeded`
- `refund.succeeded`
- `subscription.active`
- `subscription.renewed`
- `subscription.updated`
- `subscription.reactivated`
- `subscription.unpaused`
- `subscription.plan_changed`
- `subscription.cancelled`
- `subscription.past_due`
- `subscription.on_hold`
- `subscription.paused`
- `subscription.failed`
- `subscription.expired`

The webhook handler verifies the Dodo signature using the raw request body and the three Standard Webhooks headers before processing any event. Event IDs are stored to make delivery retries idempotent.

## Membership lifecycle

- One-time lifetime access is granted only from a verified `payment.succeeded` event for the configured lifetime product.
- Monthly and yearly access is driven by verified subscription lifecycle events.
- Scheduled cancellation retains access until the paid-through date.
- `past_due` retains access only until Dodo's grace-period deadline.
- `on_hold`, `paused`, `failed`, and `expired` do not grant access.
- A full lifetime refund revokes lifetime access; a partial refund does not.
- Customers manage recurring billing and cancellation through the authenticated Dodo Customer Portal callable.

The Android app refreshes the server-owned entitlement when Settings opens and when the app resumes from checkout or the customer portal. A checkout return URL never grants access.

## Release gate

Before switching to live mode:

1. Confirm Dodo merchant approval and complete the merchant's identity/bank verification.
2. Create and verify all three products and their billing frequencies.
3. Deploy Functions and Firestore rules to the correct Firebase project.
4. Register the webhook and confirm signature verification in test mode.
5. Test new monthly/yearly subscriptions, renewals, scheduled cancellation, past-due grace periods, on-hold, lifetime purchase, full/partial lifetime refunds, portal access, and restoration after reinstall/sign-in.
6. Confirm the Sakina website's pricing, terms, privacy, refund, and contact pages match the actual product and provider configuration.
7. Only then configure live credentials, live product IDs, and `DODO_ENVIRONMENT=live_mode`.

Do not commit credentials, webhook signing secrets, or customer data to this repository.
