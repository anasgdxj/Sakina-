# Sakina website migration preview

The public site additions are staged in `/site` and served from this Worker:

- Preview URL: https://sakina-site-preview-origin.anasgdxj.workers.dev/
- Source repository: `anasgdxj/Sakina-`
- Source branch: `feat/dodo-payments-foundation`
- Served directory: `site/`

The Worker is a temporary read-only preview origin. It fetches each asset from the public GitHub raw-content endpoint for the staging branch. It does not expose admin APIs, D1 databases, Firebase tokens, Telegram credentials, or payment secrets.

Every response carries `X-Robots-Tag: noindex, nofollow`, `Cache-Control: no-store`, restrictive browser permissions and MIME types selected by file extension. Only GET and HEAD are accepted. The Worker rejects path traversal and backslash paths.

## Production integration is not complete

The existing Sakina Pages project `sakina-site` has not been replaced. Keep its current homepage, pricing, terms, privacy, refund, and contact routes intact.

Before cutover:

1. Recover or reconstruct the existing Sakina public-site source without losing its legal and pricing content.
2. Merge the tools, Quran TV, and shareable verse routes into the real Sakina site source.
3. Replace the staging `robots.txt` policy with an indexing policy and generate the production sitemap.
4. Configure production canonical URLs and connect public contact/review forms to the Sakina platform API.
5. Verify the app/site sign-in, contact, review, prayer-time and Quran TV flows.
6. Deploy a new Sakina Pages production release and verify rollback.
7. Only then consider retiring Noor Al-Abad resources.

Tanzil's Uthmani Quran text, metadata and notice are preserved from the original source. EveryAyah recitation URLs and the AlAdhan prayer calculation integration remain in the staged pages. The Qibla tool requests geolocation only after an explicit user action.
