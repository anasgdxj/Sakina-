# Sakeenah 2.0.12 (Android build 36)

## Compatibility

- Keeps the existing Android application ID so this update can replace the compatible Noor/Sakeenah installation.
- Uses the existing Noor upload signing certificate; the release workflow verifies both certificate fingerprints.
- Increments Android versionCode to 36 so it can update a previously installed build 35.

## Reliability changes

- Removes Room's destructive migration fallback so an unknown schema upgrade cannot silently erase local guest data.
- Makes profile initialization idempotent and ensures profile field updates wait for initialization.
- Sanitizes Firestore bookmark document identifiers while retaining legacy IDs for common Quran references.
- Prevents duplicate bookmark writes from replacing the original creation timestamp.

## Verification required for this build

- Flutter analysis and widget tests.
- Kotlin unit/Robolectric tests.
- Firestore rules emulator tests.
- Signed APK package, version, and certificate verification for each supported ABI.

This CI artifact is a test build. Do not publish a public release until installation and feature checks on supported physical Android devices are complete.
