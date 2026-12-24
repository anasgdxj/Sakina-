# Sakina unified site and admin preview

## Preview URLs

- Unified Sakina website: https://sakina-unified-preview.anasgdxj.workers.dev/
- Rebranded Sakina admin preview: https://sakina-unified-preview.anasgdxj.workers.dev/admin-preview/
- Existing live admin (unchanged): https://noor-alabad-admin.pages.dev/

## Architecture

The approved direction is to reuse the existing Noor website and admin as the production base for Sakina. This preview demonstrates that approach; it does not deploy to production.

- Website and admin source: `anasgdxj/Eternal-Light-`, branch `migration/sakina-site-admin`, commit `a640b1a7c82dce77d2b34984ca5619b0414b112f`.
- Public website files: `website/` (homepage, tools, prayer times, Qibla, Tasbih, TV Quran, verses, privacy, pricing, terms, refund, contact).
- Existing admin source: `dashboard/`, rebranded as Sakina and extended with a contact inbox.
- Static site content is served from the immutable GitHub source commit. The API bridge forwards the allowed public/admin endpoints to the Cloudflare Pages preview deployment `https://127d37cd.noor-alabad-preview.pages.dev`.
- That Pages preview deployment is built from the same migration branch and its preview-only `SITE_DB` binding points to the Sakina staging D1 database `sakina-platform`.
- The existing APK route `/downloads/app-release.apk` is proxied from the current production Noor host `https://noor-alabad.pages.dev`; the APK URL itself is not renamed or replaced.
- Firebase Authentication remains on the existing `noor-forever` project, so the existing Google account identity is preserved.

## Staging safety

- The Pages preview project `noor-alabad-preview` has production deployments disabled.
- Admin membership, plan, review, audit and contact-inbox actions in this preview write only to the Sakina staging D1 database.
- Public review/contact and admin endpoints are allow-listed. Checkout, Dodo webhooks, production payment endpoints and publisher delivery are not proxied.
- The Worker adds `X-Robots-Tag: noindex, nofollow`, a noindex meta tag, `Cache-Control: no-store`, and a blocking `/robots.txt`.
- Only GET/HEAD are accepted for pages/assets. API requests are limited to the public contact/review/site-stats/plans routes and the existing dashboard admin routes with GET/POST/PATCH as required.
- The production Pages projects `noor-alabad` and `noor-alabad-admin`, production D1 `noor-alabad-public-site`, Firebase, Dodo settings and Noor backups have not been modified.

## Current commercial state

- Sakina Plus catalog: $2.99 monthly, $24.99 yearly, $59.99 lifetime.
- The pricing page lists only the currently implemented Plus capability: advanced 30-day Khatmah/habit analytics.
- Core Quran, adhkar and worship features remain free. Cloud sync is available to signed-in users.
- Payment is still disabled. The preview does not accept or collect card details and does not create Dodo checkouts.
- The contact form stores the name, email, subject and message in the staging D1 inbox. It stores a one-way SHA-256 IP digest for rate limiting, not the raw IP. A staging POST test returned HTTP 202; the test row was then deleted. The existing admin preview includes the inbox. Automatic email notifications are not configured.

## Remaining before production cutover

- Test Google sign-in and the new contact inbox in a real browser session using the owner's existing admin account.
- Submit a staging contact form message and verify it appears in the admin inbox; then mark it read/resolved.
- Review legal/operator details and the refund policy for the merchant's jurisdiction. The site truthfully says the project is currently independently operated and does not claim a registered company.
- Configure Dodo product IDs, API key and webhook key only after merchant approval; then test checkout, renewal, cancellation, refund and portal flows.
- Back up production D1 and Pages assets before any production schema migration or deployment.
- Merge PRs and deploy to the existing Noor Pages projects only after acceptance. Do not delete Noor resources until the Sakina production cutover is verified and backups are confirmed.
