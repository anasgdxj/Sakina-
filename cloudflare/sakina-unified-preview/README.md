# Sakina unified site/admin migration preview

Preview URL:

- https://sakina-unified-preview.anasgdxj.workers.dev/

This preview now uses the existing Noor Al-Abad Cloudflare Pages resources as the source of Sakina's website and administration:

- Website source: `anasgdxj/Eternal-Light-`, branch `migration/sakina-site-admin`, directory `website/`.
- Existing private admin: `https://noor-alabad-admin.pages.dev/`.
- Existing Firebase web project: `noor-forever`.
- Existing public Pages API: `https://noor-alabad.pages.dev/api/` for the preview's read-only public GET endpoints.
- The Sakina migration branch contains the rebranded homepage and admin source; this preview loads that website source directly from GitHub without publishing it to production.

The existing website source already includes the tools, prayer times, Qibla, Tasbih, TV Quran experience, and shareable verse pages. The preview homepage links to these existing routes and to the current admin.

All preview HTML responses receive a noindex meta tag and `X-Robots-Tag: noindex, nofollow`; `/robots.txt` disallows indexing. Only GET/HEAD requests are accepted. Public API proxying is restricted to the existing public GET endpoints. No admin mutation, payment, D1, Firebase, publishing, or production deployment is performed by this Worker.

This is a review preview, not production cutover. The Cloudflare Pages site and admin projects, Firebase project, D1 databases, and Noor backups remain untouched.
