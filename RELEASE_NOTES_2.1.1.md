# Sakeenah 2.1.1 (49)

## Update compatibility
- Keeps Android application ID `com.aistudio.nooralabad.qmrkzt` and the original Noor signing certificate.
- Raises `versionCode` to 49 and `versionName` to 2.1.1 so this build updates 2.1.0 in place.

## Sakeenah Plus (redesigned)
- New dedicated "Sakeenah Plus / سكينة بلس" screen: status hero, benefits, monthly / yearly / lifetime plans, payment-method picker, activation codes, manual-transfer request, restore purchases.
- Payment channels (all verified on the server; the app never unlocks Plus by itself):
  - Google Play Billing (Play-installed builds; subscriptions + lifetime one-time product).
  - Secure hosted card checkout (Stripe: cards, Apple Pay / Google Pay) for builds installed outside Google Play.
  - Manual transfer (bank / remittance / crypto) with admin approval.
  - Activation codes (any build).
- Play-installed builds show Google Play Billing only, as required by Google Play policy.
- Last verified Plus status is honoured offline for up to 7 days (never past the real expiry, never for another account).
- Unified naming: ANASQOR / ANSIT Plus is now "Sakeenah Plus" in the app.

## Visual refresh
- Bundled real Arabic typography: IBM Plex Sans Arabic for the interface and Amiri for Quran verses and adhkar (previously the Latin-only stubs/system fallback were used). Fonts are SIL OFL licensed.
- New app-wide component theme: rounded buttons, filled inputs, dialogs, bottom sheets, sliders, snackbars and fade page transitions.
- Home: new quick-access row (Quran, Prayer, Adhkar, Habits, Plus).

## Requires on the server (Eternal-Light- PR `feat/sakeenah-plus-payments`)
- Apply D1 migration `0006_payment_channels.sql` and set provider secrets (see `docs/PAYMENTS_SETUP.md` in that repo).
- Until channels are configured they stay hidden; the app shows only what the server reports as enabled.

## Validation boundary
- CI analysis, tests and signed ABI APK checks must pass on the final head.
- Device acceptance (real Google Play test purchase, hosted checkout return, Google sign-in) is still required before public release.
- No merge or public release is authorized by this change.
