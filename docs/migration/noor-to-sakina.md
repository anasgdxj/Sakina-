# Noor Al-Abad → Sakina migration baseline

**Audit date:** 2026-12-24  
**Target:** Sakina is the only product and operating platform after cutover. Noor Al-Abad is a migration source only.

This document records verified infrastructure and data observations. It is not a deletion or cutover authorization. Existing Noor resources must remain intact until the Sakina replacements pass the acceptance checks below.

## 1. Verified Cloudflare inventory

### Pages projects

| Existing project | Verified role / configuration | Migration treatment |
|---|---|---|
| `noor-alabad` | Production site, Direct Upload; output directory `website`; no GitHub source attached to the live project | Rebuild/adapt source into Sakina repository, then deploy to `sakina-site` |
| `noor-alabad-admin` | Separate production admin Pages project; root directory `/dashboard`; Direct Upload | Port the administration capabilities into Sakina and change its API/auth integrations |
| `noor-alabad-preview` | GitHub-connected to `anasgdxj/Eternal-Light-`; preview-only production deployments disabled | Source reference only; not the production cutover target |
| `sakina-site` | Current Sakina Pages project at `sakina-site-36x.pages.dev`; Direct Upload and currently not connected to a repository | Keep this project and attach the Sakina-owned source only after the web source is committed and tested |

The Noor website, admin project, and current Sakina site are distinct Pages projects. No live project was modified during this audit.

### Unified migration preview (read-only)

A unified preview Worker is live:

- Website: `https://sakina-unified-preview.anasgdxj.workers.dev/`
- Rebranded admin preview: `https://sakina-unified-preview.anasgdxj.workers.dev/admin-preview/`
- Existing live admin: `https://noor-alabad-admin.pages.dev/`

The preview now uses the existing Noor website and admin source as Sakina's base:

- Website source: `anasgdxj/Eternal-Light-`, branch `migration/sakina-site-admin`, commit `e0d3fd9d24a530803aff2ab5aab176d3876557ba`, directory `website/`.
- Admin source: same repository and branch, directory `dashboard/`.
- Existing Firebase project: `noor-forever`.
- Existing Pages API: `https://noor-alabad.pages.dev`.

The website source already contains the homepage, privacy policy, tools, prayer times, Qibla, Tasbih, TV Quran experience, and shareable verses. Those pages are rebranded as Sakina in the migration branch. The admin preview uses the existing dashboard source with Sakina branding. Its API origin is redirected through the preview Worker to the current Cloudflare Pages preview deployment, whose `SITE_DB` binding points to the Sakina staging D1 database. Admin plan/membership/review operations therefore affect the staging copy only. Dodo checkout/webhook and production API routes are not proxied. The original live admin remains untouched.

All preview HTML receives a noindex meta tag and `X-Robots-Tag: noindex, nofollow`; `/robots.txt` disallows indexing. The Pages preview's `SITE_DB` binding points to the Sakina staging D1, while the production Pages project remains bound to `noor-alabad-public-site`. The preview API bridge supports only the existing public routes and the existing dashboard's admin endpoints; it does not forward checkout, webhook, or other production payment routes. The Sakina D1 now contains the old admin-compatible tables copied from its `legacy_noor_*` snapshot (5 users, 5 memberships, 4 plans, 4 audit rows, 3 payment providers, 4 transactions, 2 site metrics, 6 reviews, 0 cloud-sync rows); the legacy snapshot is preserved and foreign-key validation returned zero violations. The production Pages project, production D1, Firebase project, payment settings, and Noor backups were not modified.

### D1 databases

| Database | Verified contents | Migration treatment |
|---|---|---|
| `noor-alabad-public-site` | 5 app-user rows; 5 membership rows, all `free`; 4 payment attempts, all `disabled_rejected` with zero amount; 4 plan rows; 6 approved reviews; 0 cloud-sync rows | Preserve a read-only legacy snapshot; do not convert legacy rows into paid Sakina entitlements |
| `noor-alabad-membership-preview` | Membership preview tables exist; all checked tables contain zero rows | Do not treat as production data |
| `noor-alabad-publisher` | 18 content-library rows; 45 scheduled posts, all pending; 48 delivery-log rows; 0 manual-post rows; 0 stored admin-credential rows; 1 admin-session row | Preserve content/history; migrate pending posts as paused drafts; discard expired sessions |
| `sakina-contact-inbox` | Contact-message table exists; 0 rows at migration time | Copied into the new Sakina platform database and verified |

The Noor membership plan catalog has Free, Monthly, Yearly and Lifetime entries at USD 0, 2.99, 24.99 and 59.99. The provider configuration in that database is disabled (including the iyzico and Paddle stubs). These records are historical configuration, not evidence that any payment was collected.

### Workers

The `noor-alabad-publisher` Worker is bound to the Noor publisher D1 database and has secret bindings named `ADMIN_PASSWORD`, `TELEGRAM_BOT_TOKEN`, and `TELEGRAM_CHAT_ID`. Secret values are intentionally not exported or copied into source control.

Its code has a minute-level schedule and can publish/send content. Therefore, its scheduler and Telegram delivery must **not** be duplicated or re-enabled for Sakina until the target channel, credentials, timezone, and publishing queue are confirmed. The 45 pending records must not be sent automatically during migration.

## 2. Verified source-code locations

The Noor GitHub repository is `anasgdxj/Eternal-Light-` (branch `main`). It contains:

- `website/`: public website, Quran/TV experience, tools, privacy pages, sitemap, translations and static assets.
- `dashboard/`: private administration UI (`index.html`, `admin.js`, `admin.css`, `firebase-config.js`).
- `functions/`: Cloudflare Pages Functions for admin membership/reviews, membership sync, payment readiness, site statistics and downloads.
- `migrations/noor-alabad-public-site/`: the D1 schema and subsequent membership/analytics migrations.

The current Sakina repository is `anasgdxj/Sakina-`, branch `feat/dodo-payments-foundation`. It currently contains the Android app and Firebase Functions/Dodo foundation, but no committed website or admin frontend source.

The Noor admin frontend currently points to `https://noor-alabad.pages.dev` for its API and uses email/password authentication. It cannot be copied unchanged into Sakina. A separate Sakina admin implementation now exists in `cloudflare/sakina-platform-api/`, uses Google sign-in, validates Firebase ID tokens in the Worker, requires a server-side D1 role, and contains only migration, review and paused-publisher controls. It is source-only and is not deployed.

## 3. Identity and payment constraints

- The Noor dashboard and Noor website Firebase web configuration explicitly reference Firebase project ID `noor-forever`.
- The published Sakina v2.1.8 APK (`sakeenah-hybrid-release-v2.1.8-56`, released 2026-12-23) was downloaded from the repository's Actions artifact and inspected locally. Its compiled Android resource table contains `project_id=noor-forever`, sender ID `1053986270945`, storage bucket `noor-forever.firebasestorage.app`, and the Android app ID. This is direct evidence from the released APK that Sakina Android already uses `noor-forever`.
- The old Noor dashboard's web Firebase config also uses `noor-forever`, so the existing Sakina app and old Noor web/admin share the same Firebase project and Auth user pool. This is not a two-project Firebase merge.
- Sakina is now pinned to the verified project by `.firebaserc`. The production `google-services.json` is still not committed (correctly; do not commit credentials/config unnecessarily), and CI continues to use a compile-only Google web-client resource.
- Sakina's Dodo Functions code uses the named Firestore database above. Dodo API/webhook secrets and product IDs have not been configured or deployed.
- Do not create a second Firebase identity or migrate users based on an assumed project ID. The canonical Firebase project must be verified against the actual Android app configuration before cutover. Preserve existing UIDs and provider identities wherever possible.
- Legacy Noor membership rows are all Free and the old payment gateway is disabled. They must not be used to grant Sakina Plus. Only verified Dodo webhook entitlements in Sakina may grant paid access.

## 4. Migration sequence

1. **Freeze the source safely:** keep Noor Pages projects, D1 databases, Workers and repository intact; capture restorable D1 exports before any data mutation.
2. **Establish Sakina identity:** completed project verification. The published Sakina Android APK and Noor web/admin configuration share Firebase project `noor-forever`. Sakina is pinned to this project, preserving the existing Auth user pool and UIDs. The web/admin origin still needs to be added to Firebase Authorized Domains.
3. **Create Sakina platform data:** create the Sakina-owned D1 database `sakina-platform` (`e249409b-2eb2-43c3-ba4a-038fe2975619`, EU jurisdiction, EEUR primary) for administration/publishing/website operations. Its schema is initialized. Legacy Noor identities, memberships, plans, payment attempts, audit records, metrics and reviews were copied into `legacy_noor_*` archive tables. The contact inbox, 18 content rows, 45 scheduled posts and 48 delivery records were copied. All 18 imported content rows are disabled; all 45 pending posts are `paused_draft`. No source database was changed. Do not merge legacy payment history into active Dodo entitlement documents.
4. **Port the admin UI and APIs:** completed as a separate Sakina-only Worker at `https://sakina-platform-api.anasgdxj.workers.dev/`. It serves the private Arabic administration UI and API, verifies Firebase ID tokens server-side, authorizes D1 roles, and logs changes. Live health/config checks passed, and unauthenticated access to admin data returned HTTP 401. Google sign-in still requires adding the Worker hostname to Firebase Authorized Domains.
5. **Port publishing as paused:** copy content and historical delivery logs; import the 45 pending posts as paused drafts. Reconfigure a Sakina-owned channel and secrets before enabling a scheduler.
6. **Bring the Sakina website under source control:** preserve the existing Sakina pricing/legal/contact experience, add the migrated capabilities, and connect `sakina-site` to the Sakina repository only after build and route verification.
7. **Verify production:** test Google sign-in on web and Android with the same UID; admin roles; user data; free vs Plus access; Dodo checkout/webhook/portal; contact forms; publisher preview; and rollback.
8. **Retire Noor only after acceptance:** remove old Pages projects, Workers, D1 databases and Firebase assets only after successful cutover, verified backups, and explicit final confirmation.

## 5. Acceptance checklist

- [x] Verified that the published Sakina Android APK and Noor web/admin configuration use the same Firebase project ID (`noor-forever`).
- [ ] Add `sakina-platform-api.anasgdxj.workers.dev` to Firebase Authentication Authorized Domains.
- [ ] Verify live Google sign-in on the admin Worker and confirm it returns the same UID as the Android app.
- [ ] Existing accounts can sign in; no duplicate identity or lost user data.
- [ ] Admin dashboard is not linked from public navigation and rejects non-admin users server-side.
- [x] Sakina admin source is separated from the Noor API and has server-side Firebase token verification and D1 role checks.
- [x] Canonical Firebase project and Web app config are deployed on the Sakina admin Worker.
- [ ] Bootstrap and verify the owner role on the first successful Google sign-in.
- [ ] Membership display is read-only from the client; Dodo webhook is the only source of paid entitlement.
- [ ] All legacy Noor records needed for audit/history are preserved and do not accidentally activate Plus.
- [ ] Publisher queue is paused until Sakina channel credentials are configured and a preview/send test is explicitly approved.
- [ ] Site routes, privacy, terms, refund, contact, pricing and return URLs work on the Sakina domain.
- [ ] Backups and rollback path are verified.
- [ ] Noor resources remain available until all checks pass.

## 6. Current status

**Completed:** infrastructure and source inventory; creation and schema initialization of the Sakina `sakina-platform` D1 database; reversible copy of selected Noor/Sakina records into archive and Sakina-owned tables; post-copy count and safety checks; and confirmation that commit `1e14820c6d9091904ac823a0facabd0b34847257` passed Android and Firebase Functions CI.

**Verified target counts:** 5 archived app users; 5 archived memberships (all Free); 4 archived plans; 4 archived payment attempts (all disabled, zero amount); 6 archived reviews; 18 publisher content rows (all disabled); 45 queue rows (all paused drafts); 48 delivery-log rows; 0 manual posts; 0 contact messages; 4 migration import markers. Safety checks found 0 enabled imported content rows, 0 unpaused imported posts, 0 non-free/non-free-status legacy memberships, 0 non-zero legacy payment records, and 0 unmatched delivery-log records.

**Completed after the initial data copy:** created and committed the Sakina platform D1 schema and private admin UI/API; deployed the admin Worker and verified `/api/health` (200, D1 connected), `/api/config` (200, Firebase configured), and `/api/admin/overview` without a token (401). Added a unified read-only preview Worker that combines the current Sakina public pages with migrated tools/TV/verses routes and preview-only navigation. Verified HTTP 200 on the homepage, pricing, privacy, tools, TV, and verses routes; verified the preview robots disallows indexing. The Google popup test on the admin Worker returned `auth/unauthorized-domain`, so its hostname must still be added to Firebase Authorized Domains.

**Not yet completed:** add the admin Worker hostname to Firebase Authorized Domains and complete a live Google sign-in/UID parity test; verify owner role bootstrap; integrate the staged website additions and contact/review APIs into the existing production Pages source; configure the Sakina publisher channel and decide when to enable publishing; activate Dodo; complete production cutover; verify durable downloadable backups; and retire Noor resources only after explicit final confirmation.

No Noor Pages project, source D1 database, Worker, secret, Firebase configuration or user account was deleted or altered. The migration copies are in the new Sakina D1 database only. The new Sakina admin Worker is live at `https://sakina-platform-api.anasgdxj.workers.dev/`; the public Sakina site deployment has not been replaced.
