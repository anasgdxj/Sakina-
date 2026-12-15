# Sakeenah production readiness

This document tracks the production candidate. It is not a declaration that the application is already production-ready.

## Release identity

- Android package: `com.aistudio.nooralabad.qmrkzt`
- Current installed baseline: `2.0.7 (31)`
- Next candidate: `2.0.8 (32)`
- Android host: Kotlin
- User interface: Flutter/Dart
- Runtime model: one Android application and one APK per supported CPU ABI; Flutter is embedded in the Kotlin host through Flutter add-to-app.
- Signing identity: must remain the original Noor Al-Abad signing certificate for update compatibility.

## Completed in the current candidate branch

- ABI-aware in-app update flow using the public GitHub Releases endpoint.
- Device ABI selection, APK size validation, SHA-256 verification, and Android package-installer handoff.
- Settings interface for checking, downloading, and installing an update.
- Release workflow creates an update manifest from the built APKs and publishes APK + manifest assets only on a matching `v2.0.8` tag.
- Flutter package version and Android host version are synchronized at `2.0.8+32`.
- Hijri date / lunar-phase summary is surfaced in the existing Flutter dashboard through the Kotlin bridge.
- Firestore security tests are now a dedicated CI workflow.
- Original package name and signing-certificate checks remain mandatory in the release workflow.
- The launched runtime is one Flutter add-to-app Android application: Flutter/Dart provides the UI and Kotlin provides native services; it is not a nested APK or a WebView wrapper.
- Google sign-in is optional and guest mode remains available; phone-number or email registration is not required for guest use.
- Prayer times and Qibla support a user-triggered approximate-location lookup, 12 manual city presets, and six calculation methods. Saved coordinates remain in local app storage. Preset calculations and reminder alarms use each city's IANA time zone; device-location mode follows the Android system time zone and its daylight-saving rules.
- Android Auto Backup, cloud backup, and automatic device-transfer backups are disabled in the manifest and extraction rules. The in-app export/restore flow remains user-initiated through Android's document picker.
- App Check initialization is performed by the active Flutter launcher activity, not only by the legacy Compose activity.
- A native Android home-screen quick-tasbih widget is registered in the active Flutter host. Its increment/reset actions share the same integer-valued local tasbih_count preference used by Flutter, refresh in both directions, and are handled by a non-exported receiver so other apps cannot reset or alter the counter.


## Required gates before a public production release

1. CI: Flutter analysis, Dart tests, Kotlin unit tests, Android host build, signed release build, manifest generation, ABI/package/version/signature verification, and Firestore emulator rules tests must all pass on the exact candidate commit.
2. Device acceptance: install over 2.0.7 without clearing app data; verify no data loss; test update discovery, correct ABI selection, download, checksum rejection for a deliberately altered test file, install permission flow, and successful upgrade.
3. Feature acceptance: Quran reading/search/bookmarks, audio streaming and offline playback, prayer calculation/reminders after reboot and timezone change, Qibla sensor, adhkar/tasbih/haptics, Hijri display, local backup/restore, language and theme changes.
4. Identity and privacy: optional Google/Firebase authentication is implemented in the launched Flutter experience, with guest mode available. Arabic and English privacy-policy drafts exist, but they are not publishable until the legal publisher identity, privacy contact, age scope, jurisdiction, account-deletion route, and legal review are completed. Do not enable analytics or upload local worship activity without a visible consent decision.
5. Public distribution: publish the privacy policy and support/contact details; prepare store listing and data-safety declarations for the chosen distribution channel; publish only signed ABI APKs and their matching update manifest.
6. Feature parity: the new quick-tasbih home-screen widget is implemented for the active Flutter/Kotlin host, but the remaining legacy widget suite, floating overlay, dynamic shortcuts, share-card designer, icon switching, and TV mode are not considered ported merely because their older Compose source files exist. Any feature included in the public product must be reimplemented against the Flutter host and tested there.

## Deliberately not done

- The `v2.0.8` public release tag has not been created.
- No release has been published to GitHub Releases from this branch.
- No merge to `main` has been performed.
- The public updater has not yet completed an end-to-end test on a physical Android device.
- No claim of production readiness is made until all required gates pass.
