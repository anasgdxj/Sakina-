# Noor Al-Abad → Sakina: unified migration record

**Decision (2026-12-24):** Do not operate a separate Sakina website or admin. Reuse the existing Noor website, Noor admin and their infrastructure as the production base, rebrand them as Sakina, and connect them to the Sakina app. Noor resources remain intact until the final cutover and verified backups.

## 1. Production resources to reuse

| Existing resource | Current role | Sakina treatment |
|---|---|---|
| Cloudflare Pages `noor-alabad` | Existing production public website | Keep this project and its public URL; deploy the rebranded Sakina site here after acceptance |
| Cloudflare Pages `noor-alabad-admin` | Existing private administration UI | Keep this project and its URL; deploy the Sakina-rebranded dashboard here after acceptance |
| Cloudflare D1 `noor-alabad-public-site` | Existing production website/admin database | Preserve as the production database until a reviewed schema/data migration is ready |
| Firebase project `noor-forever` | Existing Auth/Firestore project used by the app and web admin | Keep the same project and UID identity |
| Cloudflare Worker `noor-alabad-publisher` | Existing publisher and Telegram integration | Preserve, but keep schedules and delivery paused until Sakina's channel/credentials are explicitly configured |

The separate `sakina-site-36x.pages.dev` site is not the chosen production base. Do not build or maintain a second public site there. Its source is not required for this plan.

## 2. Source branch and review state

- Website/admin repository: `anasgdxj/Eternal-Light-`.
- Migration branch: `migration/sakina-site-admin`.
- Review PR: [#100](https://github.com/anasgdxj/Eternal-Light-/pull/100) (Draft; not merged).
- Latest verified website/admin source commit: `5b367b7ca199c52529e624df955258945bd2536d`.
- Sakina Android/Firebase/Dodo repository: `anasgdxj/Sakina-`, branch `feat/dodo-payments-foundation`.
- Review PR: [#32](https://github.com/anasgdxj/Sakina-/pull/32) (Draft; not merged).

The Noor website branch now contains Sakina branding across the homepage and existing tools, plus pricing, terms, refund and contact pages. It retains the existing Quran/TV experience and privacy page, with the privacy disclosures corrected for Sakina's actual Google sign-in, cloud sync and Android permissions.

The reused dashboard is rebranded as Sakina and includes a contact inbox. The dashboard's existing Firebase admin gate remains in place. The contact inbox lists new messages and supports marking them read or resolved.

## 3. Unified staging preview

- Unified website preview: https://sakina-unified-preview.anasgdxj.workers.dev/
- Admin preview: https://sakina-unified-preview.anasgdxj.workers.dev/admin-preview/
- Existing live production admin (unchanged): https://noor-alabad-admin.pages.dev/

The preview Worker serves static site and admin source from immutable migration-branch commit `5b367b7ca199c52529e624df955258945bd2536d`. It forwards only the allow-listed public APIs to the Cloudflare Pages preview deployment `https://127d37cd.noor-alabad-preview.pages.dev`. That preview project is GitHub-connected to the migration branch, has production deployments disabled, and binds its `SITE_DB` to Sakina staging D1. All `/api/admin/*` endpoints are blocked by the Worker with HTTP 503 for every method.

The Sakina homepage links to a dedicated `/download/` status page because the Sakina APK is not published yet. The hero and prayer visuals are CSS-based concept mockups, not screenshots of the older ANSIT app. The preview returns HTTP 410 for `/downloads/app-release.apk` and never serves the old Noor APK as Sakina. The existing APK URL on the live Noor production site remains unchanged. Before production cutover, archive the original Noor APK at a separate path and publish the Sakina APK under its own release path. The Worker adds noindex protections and blocks search indexing.

The rebranded admin interface is currently a UI preview only; its admin APIs are disabled with HTTP 503, so it cannot read or mutate membership, plan, review, audit or contact-inbox data. Checkout, Dodo webhooks, production payment endpoints and publisher delivery are not proxied. Firebase authentication on the Worker preview hostname has not yet been verified. The live Noor website/admin and production database have not been modified.

## 4. Sakina staging database

The Sakina staging D1 database `sakina-platform` contains both the new Sakina platform tables and an immutable `legacy_noor_*` snapshot. The compatibility migration `cloudflare/d1/migrations/0003_noor_admin_compat.sql` copied the old dashboard's expected tables from that snapshot:

| Compatibility table | Rows copied |
|---|---:|
| `app_users` | 5 |
| `memberships` | 5 |
| `membership_plans` | 4 |
| `membership_audit_logs` | 4 |
| `payment_providers` | 3 |
| `payment_transactions` | 4 |
| `site_metrics` | 2 |
| `site_reviews` | 6 |
| `user_cloud_sync` | 0 |

Foreign-key validation returned zero violations. The legacy snapshot remains unchanged. The Pages preview's `SITE_DB` uses this Sakina staging database; production `noor-alabad` still uses `noor-alabad-public-site`.

The Sakina Plus staging catalog is set to $2.99 monthly, $24.99 yearly and $59.99 lifetime. Only advanced 30-day Khatmah/habit analytics is presented as a paid feature because it is the only Plus feature currently implemented and gated. Cloud sync is available to signed-in users; unimplemented fonts, alternate icons, floating styles and unlimited custom reminders are not advertised. Payment providers remain disabled.

## 5. Contact and privacy

The new contact form writes to the staging D1 `contact_messages` table. It validates fields, uses a honeypot, rate-limits to three messages per 15 minutes per hashed IP, and stores a one-way SHA-256 digest rather than the raw IP. A one-time staging POST test returned HTTP 202 and its test row was deleted. The existing Sakina admin preview has a new inbox view. No automatic email notifications are configured.

The privacy page now states that:
- core features do not require login, while Google sign-in is optional for cloud sync;
- Firebase Authentication/Firestore process account and selected sync data;
- the current app does not enable Firebase Analytics or Crashlytics;
- the current app does not request `SYSTEM_ALERT_WINDOW` or run a floating Adhkar island;
- the contact form stores the submitted contact fields and a hashed IP digest for abuse prevention.

## 6. Payments and release boundaries

Sakina Firebase Functions already contain the Dodo checkout, entitlement, webhook and customer-portal foundation. However, Dodo merchant approval, product IDs, API key and webhook key are not configured. No live checkout or payment collection is enabled.

Before production cutover:
1. Test Google sign-in and the admin inbox in a real browser session.
2. Submit a staging contact message and verify it appears in the inbox; mark it read/resolved.
3. Review the public operator/legal details and refund policy for the actual merchant jurisdiction.
4. Configure Dodo only after merchant approval, then test checkout, renewal, cancellation, refund and customer portal.
5. Export/verify backups of production D1 and site assets.
6. Deploy the Sakina site/admin to the existing `noor-alabad` and `noor-alabad-admin` Pages projects, not a new Sakina Pages project.
7. Verify login, website routes, APK download, API, memberships, privacy, and payments before considering any Noor cleanup.

**No Noor production resource has been deleted or overwritten. Do not delete the old project, D1 database, Worker, Firebase project, or backups until the Sakina production cutover is accepted and verified.**
