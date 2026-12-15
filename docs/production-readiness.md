# Sakeenah production readiness

This document tracks the production candidate. It is not a declaration that the application is already production-ready.

## Release identity

- Android package: `com.aistudio.nooralabad.qmrkzt`
- Current installed baseline: `2.0.7 (31)`
- Current candidate artifact previously built: `2.0.9 (33)`
- Android host: Kotlin
- User interface: Flutter/Dart
- Runtime model: one Android application and one APK per supported CPU ABI; Flutter is embedded in the Kotlin host through Flutter add-to-app.
- Signing identity: must remain the original Noor Al-Abad signing certificate for update compatibility.

## Verified foundation in the candidate branch

- ABI-aware in-app update flow with device ABI selection, APK size validation, SHA-256 verification and Android package-installer handoff.
- Settings UI for checking, downloading and installing updates.
- Flutter package and Android host release identity synchronized at `2.0.9+33`.
- Original package name and signing-certificate checks are mandatory in the release workflow.
- The launched runtime is one Flutter add-to-app Android application: Flutter/Dart provides the UI and Kotlin provides native services; it is not a nested APK or a WebView wrapper.
- Google sign-in is optional and guest mode remains available; phone-number or email registration is not required for guest use.
- Prayer times and Qibla support user-triggered approximate location, manual city presets and calculation methods. Coordinates remain local; there is no background location tracking.
- Prayer alarms use city/device time-zone handling and native rescheduling receivers.
- Android Auto Backup and automatic device-transfer backups are disabled; user-initiated export/restore remains available.
- App Check initialization is performed by the active Flutter launcher activity.
- A native Android home-screen quick-tasbih widget is registered in the active Flutter host and shares its counter with Flutter.
- Quran text assets and repository validation cover all 114 surahs and 6,236 ayahs.
- Islamic Library includes Asma Allah, Khatmah, curated adhkar, Islamic knowledge, daily wird, journal and Hijri calendar tabs.
- Flutter screens exist for Quran, prayer/Qibla, adhkar/tasbih, assistant, habits, share-card design and settings.
- Quran playback uses a Kotlin foreground media service and audio-focus handling.

## Feature parity

The detailed source-to-source comparison is maintained in [feature-parity-audit.md](feature-parity-audit.md). The remaining legacy feature groups now have implementations in the active Flutter/Kotlin candidate. Their physical-device acceptance and the ANASQOR Plus endpoint check remain outstanding:

1. Quran and adhkar widgets: pin, resize, refresh and route acceptance on Android launchers.
2. System-wide floating adhkar: overlay permission, notification stop and Android 14+ service policy.
3. App icon aliases: launcher cache refresh on different Android launchers.
4. Khushu timer: restore after app process recreation.
5. ANASQOR Plus: confirm the configured API endpoint and Google-token membership payload. No email/phone signup or checkout flow was added.
6. Dhikr Sphere: physical haptics and interaction acceptance.
7. Legacy shortcut destinations: launch and route checks for Quran, tasbih and morning/evening adhkar.

Some legacy screens have already been integrated as tabs in the Flutter Islamic Library; do not count the old Compose files as separate migrated features.

## Required gates before a public production release

1. CI on the exact final candidate: Flutter analysis, Dart/widget tests, Kotlin unit tests, Android host build, signed release build, manifest generation, ABI/package/version/signature verification and Firestore rules tests.
2. Device acceptance: install over 2.0.7 without clearing app data; verify data retention; test update discovery, ABI selection, download, checksum rejection for a deliberately altered test file, install permission and upgrade.
3. Feature acceptance: Quran reading/search/bookmarks, full audio streaming/offline playback, prayer calculations/reminders after reboot and time-zone change, Qibla sensor, adhkar/tasbih/haptics, Hijri calendar, local backup/restore, language/theme changes, all widgets and any overlay/icon features included in the release.
4. System feature acceptance: test the two new widgets, overlay permission and foreground stop notification, launcher alias changes, focus timer restore, and legacy shortcut routes on physical Android launchers.
5. ANASQOR Plus: confirm the service endpoint, current plans and optional Firebase ID-token membership response. Do not add phone/email registration or expose checkout while payment is disabled.
6. Identity and privacy: Arabic and English privacy-policy drafts are not publishable until legal publisher identity, privacy contact, age scope, jurisdiction, account-deletion route and legal review are completed. Do not enable analytics or upload local worship activity without a visible consent decision.
7. Public distribution: publish the privacy policy and support details; prepare store listing and data-safety declarations; publish only signed ABI APKs and their matching update manifest.
8. Do not publish or claim production readiness until all feature-parity and device-acceptance gates pass.

## Deliberately not done

- The `v2.0.9` public release tag has not been created.
- No public release has been published to GitHub Releases from this branch.
- No merge to `main` has been performed.
- The updater and newly ported widgets, overlay, launcher icons, Khushu timer and shortcuts have not completed end-to-end physical-device acceptance.
- No physical-device acceptance has been performed by CI; CI cannot validate sensors, launcher widgets, overlay permissions, installer UX or audio behavior on a user's device.
