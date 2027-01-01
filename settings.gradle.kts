pluginManagement {
  plugins {
    id("com.android.library") version "9.1.1"
  }
  repositories {
    google {
      content {
        includeGroupByRegex("com\\.android.*")
        includeGroupByRegex("com\\.google.*")
        includeGroupByRegex("androidx.*")
      }
    }
    mavenCentral()
    gradlePluginPortal()
  }
}

plugins { id("org.gradle.toolchains.foojay-resolver-convention") version "1.0.0" }

dependencyResolutionManagement {
  repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
  repositories {
    google()
    mavenCentral()
    val flutterStorageUrl = System.getenv("FLUTTER_STORAGE_BASE_URL") ?: "https://storage.googleapis.com"
    maven("$flutterStorageUrl/download.flutter.io")
  }
}

rootProject.name = "Sakeenah"

include(":app")

// Flutter add-to-app module. Run `flutter pub get` in flutter_app before Gradle builds.
val flutterModuleInclude = File(settingsDir, "flutter_app/.android/include_flutter.groovy")
check(flutterModuleInclude.isFile) {
  "Flutter module metadata is missing. Run 'flutter pub get' in flutter_app before building Android."
}
apply(from = flutterModuleInclude)
