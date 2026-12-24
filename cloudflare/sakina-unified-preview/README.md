# Sakina unified site/admin migration preview

Preview URL:

- Website: https://sakina-unified-preview.anasgdxj.workers.dev/
- Rebranded admin preview (read-only): https://sakina-unified-preview.anasgdxj.workers.dev/admin-preview/
- Existing live admin: https://noor-alabad-admin.pages.dev/

The preview uses the existing Noor website and administration as the Sakina base:

- Website source: `anasgdxj/Eternal-Light-`, branch `migration/sakina-site-admin`, immutable source commit `e0d3fd9d24a530803aff2ab5aab176d3876557ba`, directory `website/`.
- Existing admin source: same repository and branch, directory `dashboard/`.
- Existing admin production Pages project: `noor-alabad-admin`.
- Existing Firebase web project: `noor-forever`.
- Existing public Pages API: `https://noor-alabad.pages.dev`.

The website source includes the homepage, privacy policy, free tools, prayer times, Qibla, Tasbih, TV Quran experience, and shareable verse pages. The migration branch rebrands those pages as Sakina while preserving their existing structure and feature code.

The `/admin-preview/` route serves the rebranded dashboard source from the migration branch. Its API origin is rewritten to this preview, which forwards the allowed admin and public API routes to the isolated Cloudflare Pages preview deployment. That Pages deployment binds `SITE_DB` to the Sakina staging D1 database, so membership, plan, review and audit changes made through the preview admin affect staging only. Dodo checkout/webhook endpoints and production APIs are not proxied. Firebase authentication uses the existing `noor-forever` project. The live admin remains available at the original admin URL.

All preview HTML receives a noindex meta tag and `X-Robots-Tag: noindex, nofollow`; `/robots.txt` disallows indexing. Only GET/HEAD are accepted. Public API proxying is restricted to public GET endpoints.

This is a review preview, not production cutover. The Cloudflare Pages site and admin projects, Firebase project, D1 databases, Dodo configuration, and Noor backups are not modified by the preview.
