# Flutter + Kotlin hybrid readiness audit

Audit target: `integration/flutter-validation-20261214`

## Current verified architecture

- The Android launcher is the root app's Kotlin/Jetpack Compose `com.example.MainActivity`.
- Root `settings.gradle.kts` includes only `:app`.
- Root Gradle plugins do not include Flutter's Gradle plugin.
- Flutter source exists under `flutter_app/` with its own `pubspec.yaml`, Dart UI, a Flutter `MainActivity`, and a Kotlin platform plugin.
- The Flutter Android directory does not currently contain a complete standalone Android Gradle host module, and the root build does not include it.

**Conclusion:** the existing release APK is Kotlin/Compose only. The Flutter source is not yet packaged into that APK.

## Functional issues found in Flutter source

1. **Prayer schedule is hard-coded to Makkah.** `flutter_app/lib/data/offline_corpus.dart` defines `defaultMakkahSchedule` with fixed clock times, and `nextPrayerForNow()` always reads that list. `PrayerQiblaScreen` displays that schedule even when the user selects another city. This makes the displayed prayer times incorrect for selected cities and dates.
2. **Notification toggle schedules Makkah coordinates.** `flutter_app/lib/ui/screens/sakeenah_shell.dart` calls `schedulePrayerReminders` with latitude `21.4225` and longitude `39.8262`. This can schedule reminders for Makkah regardless of the selected city or device location.
3. **Flutter-to-native integration is not in the active launcher.** The Flutter bridge/plugin has method and event channels, but the active root `MainActivity` does not launch Flutter or register that plugin.

## Required work before production integration

- Implement prayer-time calculation from selected or permission-approved device coordinates and the selected calculation method; remove fixed Makkah clock times from user-facing live schedule and next-prayer calculations.
- Use one persisted location source for the prayer display and notification scheduler. Never silently substitute Makkah when a user's location is unknown.
- Complete Flutter add-to-app Gradle integration using the Flutter SDK's generated module configuration; register the native plugin once and keep the existing Kotlin audio, notification, database, and authentication services.
- Add bridge contract tests and Android instrumentation tests for permission results, qibla sensor lifecycle, audio state, background playback, notification scheduling, and process recreation.
- Validate data migration and backup/rollback before importing Noor al-Abad user data.
- Run `flutter analyze`, `flutter test`, Android unit tests, and a signed release build before treating the hybrid APK as releasable.

## Safety boundary

No changes are made to `main`. This audit does not claim that Flutter is integrated or that the hybrid APK is ready.
