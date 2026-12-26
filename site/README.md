# Sakina website extensions — staging source

This directory contains a staged port of the independent features from the former Noor/Ansit website into Sakina:

- `/tools/`: prayer times by city, Qibla direction with explicit location permission, and a local-only tasbih counter.
- `/tv/`: large-screen Quran reader and recitation experience.
- `/verses/`: shareable Quranic verse pages.

The original Sakina public website at `https://sakina-site-36x.pages.dev` remains unchanged. This source is intended for staging and review before any production integration.

## Attribution and data integrity

- The Uthmani Quran text and metadata are copied byte-for-byte from the existing Tanzil-backed source.
- `TANZIL_NOTICE.txt` is preserved unmodified.
- Audio URLs continue to use EveryAyah.
- The prayer-time feature continues to use AlAdhan and discloses its calculation method.
- No Noor website analytics module or old administration endpoint is included.
- Browser storage keys and global i18n namespace have been renamed to Sakina to isolate this site from the old brand.

## Staging safeguards

- `robots.txt` disallows indexing while this is a preview.
- No D1 binding, admin endpoint, payment flow or secrets are used by these static pages.
- The Quran reading text is a local static asset; the reader may cache it locally for offline use.
- Do not deploy this directory as the root of `sakina-site` until the existing homepage, pricing, terms, privacy, refund and contact pages have been integrated or preserved.
- Before production deployment, replace the staging robots policy with an allow-all policy and regenerate the canonical sitemap for the Sakina domain.
