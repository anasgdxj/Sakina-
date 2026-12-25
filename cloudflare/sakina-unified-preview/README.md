# Sakina unified site and admin preview

## Preview URLs

- Unified Sakina website: https://sakina-unified-preview.anasgdxj.workers.dev/
- Rebranded admin interface preview: https://sakina-unified-preview.anasgdxj.workers.dev/admin-preview/
- Download status page: https://sakina-unified-preview.anasgdxj.workers.dev/download/
- Existing live Noor admin (unchanged): https://noor-alabad-admin.pages.dev/

## Architecture

The approved direction is to reuse the existing Noor website and admin as the production base for Sakina. This Worker is a review preview only; it does not deploy to production.

- Website and admin source: `anasgdxj/Eternal-Light-`, branch `migration/sakina-site-admin`, immutable commit `2475cadd61669171482001a1f8656c9a2651ec25`.
- Public website files: `website/` (homepage, privacy, free tools, prayer times, Qibla, Tasbih, TV Quran, shareable verses and related pages).
- Admin source: `dashboard/`, rebranded as Sakina while retaining its Firebase admin authorization gate.
- The Worker serves site and admin files from that exact immutable GitHub commit.
- Allow-listed public API routes are forwarded to the isolated Cloudflare Pages preview deployment `https://127d37cd.noor-alabad-preview.pages.dev`.
- Firebase configuration remains on the existing `noor-forever` project. Authentication on the Worker preview hostname has not yet been verified.

## Preview safety

- All HTML responses include `noindex,nofollow`; the Worker sends `X-Robots-Tag: noindex, nofollow`, `Cache-Control: no-store`, and `/robots.txt` disallows indexing.
- Only GET/HEAD are accepted for pages/assets.
- Every `/api/admin/*` route is blocked and returns HTTP 503. The dashboard is an interface preview only; it cannot read or modify memberships, plans, reviews, audit logs or contact messages.
- The Sakina download page explicitly states that the app release is not published yet. The homepage uses a clearly labeled CSS-based visual concept instead of showing the old ANSIT app screenshots. The preview returns HTTP 410 for `/downloads/app-release.apk`; it never proxies or serves the old Noor APK as if it were Sakina.
- The existing Noor APK URL on the production Noor site has not been changed. Before production cutover, archive that original APK at a distinct Noor-specific path and publish the Sakina APK under its own release path.
- Only explicitly allow-listed public API routes are proxied to the Pages preview deployment.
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
- Archive the existing Noor APK before replacing the current production Pages deployment, then attach the Sakina APK only after its release is approved.
- Review legal/operator details and refund policy for the merchant's jurisdiction.
- Configure Dodo product IDs, API key and webhook key only after merchant approval; then test checkout, renewal, cancellation, refund and portal flows.
- Back up production D1 and Pages assets before any production schema migration or deployment.
- Merge PRs and deploy to the existing Noor Pages projects only after acceptance. Do not delete Noor resources until Sakina production cutover is verified and backups are confirmed.
