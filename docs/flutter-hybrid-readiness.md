# Flutter + Kotlin hybrid readiness audit

Audit target: production candidate branch `feature/production-readiness-20261215` (updated 2026-12-15).

## Current runtime architecture

- `app/src/main/AndroidManifest.xml` declares `.FlutterHostActivity` as the Android launcher.
- `FlutterHostActivity` extends Flutter's `FlutterActivity` and registers `SakeenahNativePlugin` with the active Flutter engine.
- The root Android app includes the generated Flutter add-to-app module as `:flutter` and embeds it through `implementation(project(":flutter"))`.
- Flutter/Dart owns the visible screens and navigation. Kotlin owns Android services such as playback, alarms, sensor access, file-picker backup/restore, Google authentication bridge, and in-app APK updates.
- The result is one Android application with one package identity, not a nested app or a WebView wrapper.

## Previously identified issues and current handling

1. The original Flutter audit described an older snapshot where the Compose launcher was still active. That finding is historical and does not describe this production candidate.
2. Prayer times are calculated by the native Kotlin calculator using the selected city coordinates and calculation method. The Flutter prayer screen now offers the native preset city set and a user-triggered approximate-location flow.
3. Approximate location is requested only after the user selects “Use my current location”. The app calculates prayer times and Qibla locally and stores the chosen coordinates in local app preferences. It does not send those coordinates to Sakeenah servers or run background location tracking.
4. Prayer reminder scheduling uses the saved local coordinates and selected calculation method through Android alarms and boot/time-change rescheduling.
5. Google sign-in is optional in the active Flutter settings screen. Guest use remains available; the Flutter interface does not require a phone number or email registration.

## Verification required before public release

- CI must pass on the exact candidate commit: Flutter analysis/tests, Kotlin unit tests, Android host build, signed APK build, package/version/signature verification, and Firestore security tests.
- Test current-location permission granted, denied, approximate-only, location services disabled, fresh location, and cached-location fallback on physical Android devices.
- Test city and method persistence after force-stop/restart, and verify prayer reminders continue using the chosen coordinates/method after reboot and timezone/date changes.
- Test Qibla heading and compass calibration on multiple devices; CI cannot validate physical sensor behaviour.
- Test the signed update by installing over the previous production version without clearing data, then confirm ABI selection, download digest validation, install permission, and retained local data.
- Publish a truthful privacy policy and support contact before public distribution. Explain optional Google/Firebase authentication, Android/Google Play Services location handling, Quran audio CDN requests, GitHub update checks/downloads, and user-initiated local backup/export.
- Audit feature parity separately; widgets, floating overlay, dynamic shortcuts, share-card designer, app icon switching, Android TV mode, and membership services are not counted as ported unless implemented in the active Flutter experience and device-tested.

## Release boundary

- Do not publish a public release tag until CI and device acceptance gates pass.
- Do not merge this branch into `main` without separate approval.
