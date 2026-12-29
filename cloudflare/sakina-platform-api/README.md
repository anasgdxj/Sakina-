# Sakina Platform API and private Admin

This Cloudflare Worker is the private administration API for Sakina. It uses the Sakina-owned D1 database and serves the admin UI from the same origin when deployed with Wrangler assets.

## Security model

- Firebase ID tokens are verified cryptographically against Google's Secure Token JWKS.
- The verifier requires the configured Sakina Firebase project ID, correct issuer/audience, unexpired token, verified email and the `google.com` sign-in provider.
- Authorization is enforced on the Worker. A user is not an administrator merely because the UI is hidden.
- The first verified Google sign-in for the exact `SAKINA_OWNER_EMAIL` may bootstrap the `owner` role. All other users must already exist in `sakina_admin_roles`.
- D1 statements use prepared bindings. The UI never receives D1 credentials.
- No Noor sessions, admin passwords or Telegram tokens are reused.
- No endpoint can activate legacy content or schedule old Noor posts. Publishing remains disabled.

## Cloudflare resources

The Worker binds `DB` to the Sakina platform D1 database:

- Database: `sakina-platform`
- Database ID: `e249409b-2eb2-43c3-ba4a-038fe2975619`
- Jurisdiction: EU; primary location hint: EEUR

The existing Sakina Pages project also has `SAKINA_PLATFORM_DB` configured in its preview and production project settings for a future website deployment. The currently published Pages deployment has not yet been replaced and does not inherit a newly added project binding until a new deployment is created.

## Required runtime configuration

The deployed Worker is configured with the verified Firebase project used by the installed Sakina Android app:

- `SAKINA_FIREBASE_PROJECT_ID=noor-forever`
- `SAKINA_FIREBASE_API_KEY` (configured as a public web-app setting; do not commit it)
- `SAKINA_FIREBASE_AUTH_DOMAIN=noor-forever.firebaseapp.com`
- `SAKINA_FIREBASE_APP_ID=1:1053986270945:web:22ba64f1abad703ff711a0`
- `SAKINA_OWNER_EMAIL` (configured to the verified platform owner address)
- `SAKINA_RATE_LIMIT_SALT` (configured as a Cloudflare secret; value is not stored in Git)

**Canonical Firebase identity is now verified as `noor-forever`.** The published Sakina v2.1.8 APK's compiled Android resources contain `project_id=noor-forever` and the matching Firebase sender/bucket identity. The Noor dashboard's Web configuration also names `noor-forever`. The Sakina repository now pins the same Firebase project in `.firebaserc`. This is one shared Firebase project, not two projects to merge. Keep it and rename its display name to Sakina when Firebase Console access is available; do not delete the Firebase project.

The Firebase Authentication Authorized Domains list must include `sakina-platform-api.anasgdxj.workers.dev`. A live browser test confirmed that Firebase currently returns `auth/unauthorized-domain` for this host. Add that exact hostname under Firebase Console → Authentication → Settings → Authorized domains. Do not add a scheme or path. The public website host remains `sakina-site-36x.pages.dev`.

## Routes

- `GET /api/health`: database health and configuration status; no personal data.
- `GET /api/config`: exposes only the public Firebase web-app configuration when complete.
- `GET /api/reviews`: approved public reviews only.
- `POST /api/reviews`: submit a review for moderation; limited to 3 submissions per IP-derived hash per day.
- `GET /api/site-stats`: aggregate approved review count and average rating.
- `POST /api/contact`: validated contact form; limited to 3 submissions per IP-derived hash per hour.
- `GET /api/admin/overview`: aggregate migration, publisher, pending-review and pending-contact counts.
- `GET /api/admin/migration`: import markers and archived legacy metrics.
- `GET /api/admin/reviews?status=pending|approved|rejected|all`
- `GET /api/admin/contacts?status=NEW|READ|RESOLVED|SPAM|all`
- `PATCH /api/admin/contacts/:id`: mark a contact message read, resolved or spam
- `PATCH /api/admin/reviews/:id`: approve or reject a Sakina review.
- `GET /api/admin/publisher/content`
- `PATCH /api/admin/publisher/content/:id`: edit title/body/source URL; imported content remains disabled.
- `GET /api/admin/publisher/queue`
- `PATCH /api/admin/publisher/queue/:id`: keep paused or skip a migrated post.
- `GET /api/admin/audit`

## Deployment state

**Deployed and externally checked:** `https://sakina-platform-api.anasgdxj.workers.dev/`. `GET /api/health` returned HTTP 200 with D1 connected, Firebase configured and publishing disabled. `GET /api/config` returned the matching `noor-forever` Web app configuration. An unauthenticated `GET /api/admin/overview` returned HTTP 401. The page loaded its Firebase configuration in a browser test. Google sign-in itself is blocked only by the missing Authorized Domains entry described above. The Worker has no cron trigger and cannot send Telegram messages.


## Reusing the existing Noor admin schema in Sakina staging

The Sakina D1 database now contains the compatibility tables expected by the existing Noor Pages Functions and admin UI:

- `app_users`: 5 users
- `memberships`: 5 memberships
- `membership_plans`: 4 plans
- `membership_audit_logs`: 4 audit records
- `payment_providers`: 3 providers
- `payment_transactions`: 4 transactions
- `site_metrics`: 2 metrics
- `site_reviews`: 6 reviews
- `user_cloud_sync`: 0 rows

These rows were copied from the pre-existing `legacy_noor_*` snapshot in the Sakina staging D1. The legacy tables remain unchanged. The compatibility migration is tracked at `cloudflare/d1/migrations/0003_noor_admin_compat.sql`. Foreign-key check returned zero violations.

The Cloudflare Pages preview project `noor-alabad-preview` now binds its preview-only `SITE_DB` to this Sakina D1 database. The production Pages project remains bound to `noor-alabad-public-site`; it was not changed.
