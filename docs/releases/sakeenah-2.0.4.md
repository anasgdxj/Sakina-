# Sakeenah 2.0.4 — build 28

Release candidate prepared from the independent Flutter/Kotlin integration branch.

- Flutter/Dart module is embedded into the existing Android host through Flutter's add-to-app Gradle integration.
- Android-native Kotlin services are exposed to Flutter through MethodChannel and EventChannel.
- The existing Kotlin/Jetpack Compose workspace remains available from the Flutter settings screen.
- Existing Android application ID and Noor signing certificate are preserved so this release can update the prior installed app.
- Flutter analysis and tests passed on the integration validation run before this version bump.
- The signed APK is considered releasable only after the release workflow completes its Android build, unit tests, package/version check, and certificate verification.
