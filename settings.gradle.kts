pluginManagement {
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
  val flutterStorageUrl = System.getenv("FLUTTER_STORAGE_BASE_URL") ?: "https://storage.googleapis.com"
  repositories {
    google()
    mavenCentral()
    maven("$flutterStorageUrl/download.flutter.io")
  }
}

rootProject.name = "Sakeenah"

include(":app")

// The Flutter module scaffold is generated from flutter_app/ before Gradle runs.
val flutterModuleSettings = File(settingsDir, "flutter_app/.android/include_flutter.groovy")
check(flutterModuleSettings.isFile) {
  "Flutter module is not prepared. Run: bash scripts/prepare_flutter_module.sh"
}
apply(from = flutterModuleSettings)
