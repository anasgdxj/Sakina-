# Noor-compatible release setup

This branch prepares the Sakina codebase to be delivered as an in-place update to the installed Noor Al-Abad Android app.

## Identity constraints

- Android application ID: `com.aistudio.nooralabad.qmrkzt`
- Version name: `2.0.0`
- Version code: `24`
- Expected signing certificate SHA-256:
  `7D:C1:55:20:EB:45:A1:43:BD:FA:A2:F2:BC:21:37:70:42:2E:56:ED:5E:8A:DE:C8:AA:91:CB:7D:41:7E:3A:F1`

Do not merge or distribute a release unless the APK verification step passes. Do not replace the signing key with a newly generated key.

## Migration scope: functionality only, not Noor's visual design

The target product identity and visual system are **Sakina (سَكِينَة)**. This migration must not copy Noor Al-Abad's visual design into Sakina.

Keep Sakina's existing UI/UX and design system intact, including its:
- screen layouts, navigation presentation, components, and interaction patterns;
- colors, typography, spacing, shapes, animations, and visual effects;
- launcher artwork, icons, illustrations, screenshots, and other branded visual assets.

Transfer or reimplement only the required product capabilities and operational infrastructure from Noor, adapting them to Sakina's architecture and UX. Examples include Quran and Islamic content functionality, prayer calculations and reminders, widgets, audio/download behavior, backup/restore, telemetry, update delivery, backend APIs, and private administration capabilities.

Do not blindly copy Noor UI files, theme resources, drawable assets, fonts, or screen implementations. For every capability moved, integrate it through Sakina-native screens and components. Keep the public website, Android app, backend APIs, and private admin dashboard as separate deployable surfaces even when maintained in this single repository. The admin dashboard must not be linked or exposed as a public visitor-facing page.

This scope rule does not authorize changing the Android application ID or signing certificate: those remain compatibility constraints for an in-place update of the installed Noor app.

## Required GitHub Actions secrets

In the Sakina repository, open **Settings → Secrets and variables → Actions → New repository secret** and add:

| Secret | Value |
|---|---|
| `NOOR_KEYSTORE_BASE64` | Base64 encoding of the original Noor JKS keystore |
| `NOOR_STORE_PASSWORD` | Original keystore password |
| `NOOR_KEY_PASSWORD` | Original key password for alias `upload` |

The keystore must be the original Noor signing key. A certificate fingerprint cannot be used to reconstruct a keystore or its passwords. Never commit the JKS, passwords, Base64 keystore, or Firebase configuration containing private credentials to the repository.

### Creating the Base64 values locally

macOS/Linux:
```bash
base64 -w 0 noor-upload.jks
```

On macOS, use `base64 < file | tr -d '\\n'` instead of `base64 -w 0`.

Add the resulting keystore value directly in GitHub Secrets. Do not paste it into chat, issues, pull requests, or source files.

## Firebase configuration

The Android client configuration `app/google-services.json` has been copied from the Noor repository into this branch. It identifies Firebase project `noor-forever` and the Android package `com.aistudio.nooralabad.qmrkzt`. Treat this file as client configuration, not as the signing key. Keep it aligned with the intended Firebase project and review Firebase security rules separately. In Firebase Console, register or select an Android app whose package name is exactly:

`com.aistudio.nooralabad.qmrkzt`

Enable the required authentication providers in that same Firebase project. For Google sign-in, verify that the project's OAuth configuration includes the production signing certificate SHA-1 and the correct Web client ID. Do not assume the AI Studio applet configuration file is a replacement for `google-services.json`.

The workflow validates that the JSON includes the expected Android package before building. It does not migrate Firestore data, Authentication users, Storage objects, or security rules.

## Additional Noor deployment secrets (only when those services are migrated)

The old Noor repository references these additional Actions secrets. They are not required by the Android APK build workflow in this branch:

| Secret | Used for |
|---|---|
| `CLOUDFLARE_API_TOKEN` | Deploying the website, Functions/API, or private admin dashboard to Cloudflare |
| `CLOUDFLARE_ACCOUNT_ID` | Selecting the Cloudflare account for those deployments |
| `TELEGRAM_BOT_TOKEN` | Publishing release announcements to the Noor Telegram channel |

Add these to Sakina only when the corresponding deployment workflows and targets have been migrated and reviewed. The Telegram channel target in the legacy workflow is `@Lightforever0`; confirm whether Sakina should continue using it before enabling automated posts. Do not copy any secret value into source control.

The legacy workflows also use GitHub's automatically provided `GITHUB_TOKEN`; do not create or copy a personal token for that variable.

## Run the build

After adding the three signing secrets:

1. Open **Actions → Build Noor-compatible Android release**.
2. Select **Run workflow** on branch `integration/noor-update-identity`.
3. Wait for the signing verification step to pass.
4. Download the artifact `noor-alabad-release-v2.0.0-24`.

The workflow refuses to publish an artifact if the APK package, version code, or signing certificate does not match the expected values.

## Data continuity blockers identified in the current source

Do not install this build over the published Noor app until these items are resolved and tested:

- The Sakina source currently opens Room database `sakeenah_offline.db` (schema version 1). The existing Noor app's database name and schema have not yet been compared. Because the Android application ID is being preserved, the old app sandbox may remain after an update, but this new database name will not automatically read the old database.
- The Sakina source currently uses DataStore file `sakeenah_ui_prefs`. Its preference keys are specific to this codebase. Noor's existing preferences have not yet been compared or migrated.
- The Sakina source currently configures Firestore database ID `ai-studio-android-ce328597-4459-4147-becc-83c43e6d3e8a` in `app/src/main/res/values/firebase_applet_config.xml`. This must be checked against the intended Noor Firebase project/database. Do not assume that a new `google-services.json` changes this database ID; it does not.
- The Sakina repository currently uses Firebase Auth and Firestore paths such as `users/{uid}`, `bookmarks`, `khatmahPlans`, `habitLogs`, and `customDhikrs`. Confirm that the original Noor project has the same Firebase project, authentication provider setup, UID population, database ID, collection paths, and compatible document fields before reusing it.

A matching package and signing certificate are necessary, but not sufficient to guarantee a safe in-place upgrade. Compare the old Noor app's Room database name/schema, DataStore and SharedPreferences keys, Firebase project and Firestore database IDs, collection/document schemas, authentication behavior, and backup/restore behavior. Implement explicit Room/DataStore migrations or one-time import logic where required. Do not clear app data or uninstall the existing app as a migration workaround.
