# Noor-compatible release setup

This branch prepares the Sakina codebase to be delivered as an in-place update to the installed Noor Al-Abad Android app.

## Identity constraints

- Android application ID: `com.aistudio.nooralabad.qmrkzt`
- Version name: `2.0.0`
- Version code: `24`
- Expected signing certificate SHA-256:
  `7D:C1:55:20:EB:45:A1:43:BD:FA:A2:F2:BC:21:37:70:42:2E:56:ED:5E:8A:DE:C8:AA:91:CB:7D:41:7E:3A:F1`

Do not merge or distribute a release unless the APK verification step passes. Do not replace the signing key with a newly generated key.

## Required GitHub Actions secrets

In the Sakina repository, open **Settings → Secrets and variables → Actions → New repository secret** and add:

| Secret | Value |
|---|---|
| `NOOR_KEYSTORE_BASE64` | Base64 encoding of the original Noor JKS keystore |
| `NOOR_STORE_PASSWORD` | Original keystore password |
| `NOOR_KEY_PASSWORD` | Original key password for alias `upload` |
| `GOOGLE_SERVICES_JSON_BASE64` | Base64 encoding of the Firebase `google-services.json` file |

The keystore must be the original Noor signing key. A certificate fingerprint cannot be used to reconstruct a keystore or its passwords. Never commit the JKS, passwords, Base64 keystore, or Firebase configuration containing private credentials to the repository.

### Creating the Base64 values locally

macOS/Linux:
```bash
base64 -w 0 noor-upload.jks
base64 -w 0 google-services.json
```

On macOS, use `base64 < file | tr -d '\\n'` instead of `base64 -w 0`.

Add the resulting values directly in GitHub Secrets. Do not paste them into chat, issues, pull requests, or source files.

## Firebase configuration

Download `google-services.json` from the Firebase project that is intended to serve the Noor app. In Firebase Console, register or select an Android app whose package name is exactly:

`com.aistudio.nooralabad.qmrkzt`

Enable the required authentication providers in that same Firebase project. For Google sign-in, verify that the project's OAuth configuration includes the production signing certificate SHA-1 and the correct Web client ID. Do not assume the AI Studio applet configuration file is a replacement for `google-services.json`.

The workflow validates that the JSON includes the expected Android package before building. It does not migrate Firestore data, Authentication users, Storage objects, or security rules.

## Run the build

After adding all four secrets:

1. Open **Actions → Build Noor-compatible Android release**.
2. Select **Run workflow** on branch `integration/noor-update-identity`.
3. Wait for the signing verification step to pass.
4. Download the artifact `noor-alabad-release-v2.0.0-24`.

The workflow refuses to publish an artifact if the APK package, version code, or signing certificate does not match the expected values.

## Before installing over the existing app

A matching package and signing certificate are necessary, but not sufficient to guarantee a safe in-place upgrade. Audit Room database names and migrations, DataStore/SharedPreferences keys, Firebase project IDs, Firestore collection/document schemas, authentication behavior, and backup/restore behavior. Do not clear app data or uninstall the existing app as a migration workaround.
