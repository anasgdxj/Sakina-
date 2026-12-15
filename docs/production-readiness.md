# Sakeenah production readiness

This document tracks the production candidate. It is not a declaration that the application is already production-ready.

## Release identity

- Android package: `com.aistudio.nooralabad.qmrkzt`
- Current installed baseline: `2.0.7 (31)`
- Current candidate artifact previously built: `2.0.8 (32)`
- Android host: Kotlin
- User interface: Flutter/Dart
- Runtime model: one Android application and one APK per supported CPU ABI; Flutter is embedded in the Kotlin host through Flutter add-to-app.
- Signing identity: must remain the original Noor Al-Abad signing certificate for update compatibility.

## Verified foundation in the candidate branch

- ABI-aware in-app update flow with device ABI selection, APK size validation, SHA-256 verification and Android package-installer handoff.
- Settings UI for checking, downloading and installing updates.
- Flutter package and Android host release identity synchronized at `2.0.8+32`.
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

The detailed source-to-source comparison is maintained in [feature-parity-audit.md](feature-parity-audit.md). The following original features are still incomplete or not yet proven equivalent in the active Flutter experience:

1. System-wide floating adhkar overlay (the in-app floating tasbih is not equivalent).
2. Quran home-screen widget.
3. Adhkar home-screen widget.
4. App icon switching.
5. Dedicated Khushu / Mihrab focus experience.
6. ANASQOR Plus / membership integration.
7. Full interaction parity for the Dhikr Sphere and launcher shortcuts.

Some legacy screens have already been integrated as tabs in the Flutter Islamic Library; do not count the old Compose files as separate migrated features.

## Required gates before a public production release

1. CI on the exact final candidate: Flutter analysis, Dart/widget tests, Kotlin unit tests, Android host build, signed release build, manifest generation, ABI/package/version/signature verification and Firestore rules tests.
2. Device acceptance: install over 2.0.7 without clearing app data; verify data retention; test update discovery, ABI selection, download, checksum rejection for a deliberately altered test file, install permission and upgrade.
3. Feature acceptance: Quran reading/search/bookmarks, full audio streaming/offline playback, prayer calculations/reminders after reboot and time-zone change, Qibla sensor, adhkar/tasbih/haptics, Hijri calendar, local backup/restore, language/theme changes, all widgets and any overlay/icon features included in the release.
4. Identity and privacy: Arabic and English privacy-policy drafts are not publishable until legal publisher identity, privacy contact, age scope, jurisdiction, account-deletion route and legal review are completed. Do not enable analytics or upload local worship activity without a visible consent decision.
5. Public distribution: publish the privacy policy and support details; prepare store listing and data-safety declarations; publish only signed ABI APKs and their matching update manifest.
6. Do not publish or claim production readiness until all feature-parity and device-acceptance gates pass.

## Deliberately not done

- The `v2.0.8` public release tag has not been created.
- No public release has been published to GitHub Releases from this branch.
- No merge to `main` has been performed.
- The updater has not completed an end-to-end physical-device test.
- No physical-device acceptance has been performed by CI; CI cannot validate sensors, launcher widgets, overlay permissions, installer UX or audio behavior on a user's device.
