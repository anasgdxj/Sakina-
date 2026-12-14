# Sakeenah Flutter + Kotlin integration

Sakeenah keeps the existing Android application as the host and embeds the Flutter UI as an Android add-to-app module.

## Responsibilities

- **Flutter (Dart):** cross-platform presentation, navigation, responsive layouts, and UI screens that are migrated and verified incrementally.
- **Kotlin:** Android-native services, including Quran audio playback, prayer reminders, permissions, compass sensors, and secure file sharing.
- **Bridge:** Flutter `MethodChannel` and `EventChannel` APIs implemented by `SakeenahNativePlugin` in the Android host app.

The current Kotlin/Compose screens remain available while Flutter screens are tested and migrated. A settings entry opens the embedded Flutter experience; this is a staged migration, not a claim that every native screen has already been ported.

## Prepare and build

Install Flutter 3.50 or newer and Android/JDK 17 or newer. From the repository root run:

```bash
bash scripts/prepare_flutter_module.sh
./gradlew :app:assembleDebug
```

The preparation script generates Flutter's hidden `flutter_app/.android` module scaffolding while preserving the authored Dart sources, tests, and pubspec. That generated directory is intentionally ignored by Git and must not contain app-specific Kotlin code.

App-specific Android bridge code belongs in `app/src/main/java/com/example/bridge/`; host activities belong in the Android app module. The release workflow prepares the module, runs Dart analysis/tests, then runs Android unit tests and builds/verifies the signed APK.

## Add-to-app dependency compatibility

The host consumes the Flutter module through `include_flutter.groovy`. At this integration boundary, Android plugins whose Kotlin Gradle scripts reference `flutter.compileSdkVersion` can fail because the Flutter extension is not visible while those scripts are compiled. Keep `shared_preferences_android` pinned to `2.4.21` in `flutter_app/pubspec.yaml` until the add-to-app loader exposes that extension or the plugin build is migrated to a compatible loader. Do not remove this override without verifying a clean Android host build.

## Gradle configuration cache

The Flutter add-to-app task `compileFlutterBuildDebug` currently calls Gradle's `Task.project` at execution time, which is incompatible with Gradle configuration cache. Keep `org.gradle.configuration-cache=false` in the Android host project until the Flutter Gradle plugin supports this task without execution-time project access. This does not disable normal Gradle task/build caching.
