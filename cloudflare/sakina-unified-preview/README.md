# Sakina unified migration preview

Preview URL: https://sakina-unified-preview.anasgdxj.workers.dev/

This read-only preview combines the existing live Sakina Pages site with migrated features on one preview hostname:

- Existing pages are proxied from `https://sakina-site-36x.pages.dev`: home, pricing, terms, privacy, refund, contact and their existing assets.
- Newly staged routes are loaded from `anasgdxj/Sakina-`, branch `feat/dodo-payments-foundation`, directory `site/`:
  - `/tools/`, prayer times, Qibla, Tasbih
  - `/tv/` and local Uthmani Quran assets
  - `/verses/` and shareable verse pages

The preview homepage includes a clearly labeled navigation strip linking to the new routes. All preview responses carry `X-Robots-Tag: noindex, nofollow`, `Cache-Control: no-store`, `X-Content-Type-Options`, `Referrer-Policy`, and `X-Frame-Options`. Its `/robots.txt` disallows indexing. The Worker accepts only GET/HEAD and rejects path traversal.

No production Pages project, domain mapping, D1 database, Firebase resource, payment provider, or Noor resource is modified by this preview.

## Important boundaries

- This is a review preview, not production cutover.
- Existing legal, pricing, refund and contact pages are served from the current Sakina deployment without rewriting their content.
- Staged tools, TV, and verses are fetched from the Sakina Git branch and are not yet merged into the public production Pages deployment.
- The new public contact/review API endpoints are available on the Sakina Platform Worker, but the live Sakina public contact and review forms are not yet wired to them.
- No publishing schedule or Telegram integration is enabled.
- Do not retire Noor resources until the complete Sakina website, admin, authentication, payment and data acceptance tests are complete and backups are verified.
