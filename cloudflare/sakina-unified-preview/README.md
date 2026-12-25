# Sakina unified site and admin preview

## Preview URLs

- Unified Sakina website: https://sakina-unified-preview.anasgdxj.workers.dev/
- Rebranded admin interface preview: https://sakina-unified-preview.anasgdxj.workers.dev/admin-preview/
- Existing live admin (unchanged): https://noor-alabad-admin.pages.dev/

## Architecture

The approved direction is to reuse the existing Noor website and admin as the production base for Sakina. This Worker is a review preview only; it does not deploy to production.

- Website and admin source: `anasgdxj/Eternal-Light-`, branch `migration/sakina-site-admin`, immutable commit `af675e619d89dcdedab30f5ca2698a9628a44ae8`.
- Public website files: `website/` (homepage, privacy, free tools, prayer times, Qibla, Tasbih, TV Quran, shareable verses and related pages).
- Admin source: `dashboard/`, rebranded as Sakina while retaining its Firebase admin authorization gate.
- The Worker serves the site and admin files from that exact immutable GitHub commit.
- The allowed public API routes are forwarded to the isolated Cloudflare Pages preview deployment `https://127d37cd.noor-alabad-preview.pages.dev`.
- The existing APK route `/downloads/app-release.apk` is proxied from the current Noor host. Its path and original source URL are not changed.
- Firebase configuration remains on the existing `noor-forever` project. Authentication on the Worker preview hostname has not yet been verified.

## Preview safety

- All HTML responses include `noindex,nofollow`; the Worker sends `X-Robots-Tag: noindex, nofollow`, `Cache-Control: no-store`, and `/robots.txt` disallows indexing.
- Only GET/HEAD are accepted for pages/assets.
- Every `/api/admin/*` route is blocked at the Worker and returns HTTP 503 for GET, POST, PATCH and other methods. The preview dashboard is an interface preview only; it cannot read or modify production memberships, plans, reviews, audit logs or contact messages.
- Only the explicitly allow-listed public API routes are proxied to the Pages preview deployment.
- The Pages preview project has production deployments disabled.
- Production Pages projects `noor-alabad` and `noor-alabad-admin`, production D1, Firebase configuration, Dodo settings and Noor backups have not been modified.

## Current commercial state

- Sakina Plus catalog: $2.99 monthly, $24.99 yearly, $59.99 lifetime.
- The pricing page lists only the currently implemented Plus capability: advanced 30-day Khatmah/habit analytics.
- Core Quran, adhkar and worship features remain free.
- Payment is disabled in this preview. It does not collect card details or create Dodo checkouts.
- Public contact/review API behavior is isolated in the Pages preview environment; admin inbox review actions remain disabled in this Worker preview.

## Remaining before production cutover

- Verify Firebase authentication and authorized-domain configuration for the final chosen admin hostname.
- Test the admin dashboard and its API against the staging database in a separate authenticated staging session before enabling any admin endpoints.
- Review legal/operator details and refund policy for the merchant's jurisdiction.
- Configure Dodo product IDs, API key and webhook key only after merchant approval; then test checkout, renewal, cancellation, refund and portal flows.
- Back up production D1 and Pages assets before any production schema migration or deployment.
- Merge PRs and deploy to the existing Noor Pages projects only after acceptance. Do not delete Noor resources until Sakina production cutover is verified and backups are confirmed.
