# Sakeenah 2.1.6 (54)

## Prayer-times reliability
- Makes Flutter SharedPreferences optional for prayer settings, so a missing Pigeon platform channel does not block prayer-time calculation.
- Restores the saved city, coordinates, calculation method, and time-zone settings from the existing Android DataStore when the Flutter preferences channel is unavailable.
- Persists city and calculation-method selections through the native Android bridge as a recovery path while keeping notification preferences separate.
- Adds a Flutter bridge test covering the prayer-preferences save arguments.

## Compatibility and preservation
- Keeps Android application ID `com.aistudio.nooralabad.qmrkzt` so the update targets the existing installation.
- Keeps the original Noor signing certificate; the production workflow verifies both certificate fingerprints before an APK can be published.
- Preserves the existing Kotlin host + Flutter module architecture, Quran text reader, and native audio playback implementation.
- Uses `versionName 2.1.6` and `versionCode 54`, above the previous 2.1.5 / 53 build.

## Validation boundary
- Flutter analysis, Flutter tests, Kotlin host build, R8 keep-rule checks, ABI release validation builds, and Firestore security tests are required in CI.
- The production release must pass the original signing-certificate and package/version checks.
- The SharedPreferences recovery is not considered confirmed on the affected phone until the signed update is installed and prayer times, saved-city restoration, Qibla, and the other critical flows are exercised on-device.
