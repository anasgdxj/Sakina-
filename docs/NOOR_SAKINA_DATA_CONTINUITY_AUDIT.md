# Noor to Sakina continuity audit

## Scope

This audit covers the Android app only. Sakina's existing UI, theme, navigation, typography, assets, and interaction design remain authoritative. No Noor visual resources are to be copied.

## Verified Android identity

- Application ID in the Sakina integration branch: `com.aistudio.nooralabad.qmrkzt`.
- Sakina integration branch version: `2.0.0 (versionCode 24)`.
- Noor repository's current main-branch Gradle file reports `1.2.8 (versionCode 22)`. This is a source-repository value, not proof of the highest APK ever distributed. Before release, compare against the latest published APK/release and ensure the new versionCode is strictly greater.
- The signing workflow expects the original Noor certificate SHA-256 and checks it against the produced APK. GitHub Actions secret values cannot be read back through the GitHub repository API; successful secret presence and correctness can only be established by running the workflow and passing the signing verification step.

## Firebase configuration findings

- `app/google-services.json` in Sakina integration identifies project `noor-forever`, project number `1053986270945`, and Android package `com.aistudio.nooralabad.qmrkzt`.
- Sakina's `app/src/main/res/values/firebase_applet_config.xml` sets Firestore database ID to `ai-studio-android-ce328597-4459-4147-becc-83c43e6d3e8a`.
- Noor's repository contains Firestore rules for installations, usage_events, admin authorization, and membership/payment denial. Sakina's rules define a separate user-data model: users, bookmarks, khatmahPlans, habitLogs, and customDhikrs.
- The rules files do not establish which Firestore database IDs actually exist in the `noor-forever` project, nor whether Sakina's required collections and documents have been provisioned there. Verify the database ID in Firebase Console for project `noor-forever` before release.
- The Android Google services JSON is client configuration; it does not migrate Auth users, Firestore data, Storage objects, indexes, or rules.
- Do not replace the Firestore database ID with `(default)` or deploy either rules file blindly. Noor telemetry/admin and Sakina personal-data rules have different authorization requirements and must be combined deliberately if they share one database.

## Local data continuity findings

### Noor legacy Room database

Noor source currently defines:
- Database file: `noor_al_abad.db`
- Schema version: `2`
- Tables: `journal_entries`, `daily_wird_completions`, `knowledge_bookmarks`, `quran_tafsir_cache`
- A version 1 to 2 migration creates `quran_tafsir_cache`.

### Sakina Room database

Sakina currently defines:
- Database file: `sakeenah_offline.db`
- Schema version: `1`
- Tables: `surahs`, `ayahs`, `adhkar`, `knowledge_articles`.

These are separate databases with different schemas. Room will not automatically migrate records between them. Because the package ID is retained, the app's private data directory normally survives an in-place package update, so the legacy database file can remain available to an importer. Do not uninstall, clear app data, rename the legacy DB, or add destructive fallback migrations.

### Preferences

- Noor DataStore file: `noor_preferences`.
- Sakina DataStore file: `sakeenah_ui_prefs`.

The stores and preference keys differ. A one-time, idempotent importer must read the legacy preferences, map only semantically compatible values into Sakina's preference model, and record a migration-complete marker only after a successful transaction. GPS coordinates and personal settings should be treated as sensitive local data and must not be logged.

### Migration implementation gate

Before implementation, inspect the complete Noor backup schema and every legacy preference key, then map each supported field to an existing Sakina model/repository. Preserve unmapped legacy records in the old database and provide a rollback-safe export. Migration must be idempotent, transactional where possible, and tested with:
1. clean Sakina install;
2. upgrade over a Noor install with populated Room and DataStore;
3. partial migration followed by process death/retry;
4. corrupt or older legacy database;
5. no signed-in user and signed-in user;
6. verification that Quran seed content is not overwritten by imported user data.

No migration is complete merely because the APK installs.

## Release gate

Do not merge or distribute until:
- GitHub Actions successfully builds with the three original Noor signing secrets;
- APK package, versionCode, and SHA-256 certificate checks pass;
- latest publicly distributed versionCode is checked;
- Firebase project, Firestore database ID, Auth providers, UID continuity, rules, indexes, and data collections are verified;
- local database and preferences migration is implemented and tested;
- the private admin dashboard remains inaccessible to public visitors and absent from public navigation.
