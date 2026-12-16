# Sakeenah 2.0.14 — Build 38

## Repair and usability update

- Keep the existing Noor Android package ID and signing certificate so this version can update the installed app without uninstalling it.
- Preserve a saved prayer city, calculation method and IANA time zone when moving from the native Kotlin settings store into the Flutter interface.
- Keep prayer reminder scheduling aligned with the chosen city time zone and its daylight-saving rules.
- Add a retry action when prayer times cannot be loaded from the home screen.
- Keep the floating navigation dock from covering the final content on phone layouts, with a smaller reserved inset on tablet/rail layouts.
- Replace the crowded floating-adhkar style selector with a searchable, readable picker while keeping Plus-only styles locked.
- Keep the selected Quran reciter mapped through the native playback bridge.
- Add regression coverage for prayer time zones, saved prayer settings and reciter selection.
- Improve CI setup for the pinned Android NDK.

## Validation

Flutter analysis, Flutter tests, Kotlin host build, signed APK verification, Firestore rules tests and on-device acceptance must pass before this build is treated as production-ready.

This is a candidate build. It is not a public release until it is explicitly approved.
