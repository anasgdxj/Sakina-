# Noor to Sakina continuity audit

## Scope

This audit covers the Android app only. Sakina's existing UI, theme, navigation, typography, assets, and interaction design remain authoritative. No Noor visual resources are to be copied.

## Verified Android identity

- Application ID in the Sakina integration branch: `com.aistudio.nooralabad.qmrkzt`.
- Sakina integration branch version: `2.0.0 (versionCode 24)`.
- Latest published Noor GitHub release at audit time: `v1.2.8-22`, published 2026-12-13. VersionCode 24 is numerically higher than 22 and therefore satisfies Android's versionCode ordering based on the published GitHub release list. The signed APK actually distributed through other channels should still be checked before rollout.
- Noor repository's current main-branch Gradle file reports `1.2.8 (versionCode 22)`. This is a source-repository value, not proof of the highest APK ever distributed. Before release, compare against the latest published APK/release and ensure the new versionCode is strictly greater.
- The signing workflow expects the original Noor certificate SHA-256 and checks it against the produced APK. GitHub Actions secret values cannot be read back through the GitHub repository API; successful secret presence and correctness can only be established by running the workflow and passing the signing verification step.

## Firebase configuration findings

- `app/google-services.json` in Sakina integration identifies project `noor-forever`, project number `1053986270945`, and Android package `com.aistudio.nooralabad.qmrkzt`.
- Noor's Android client initializes Firestore with `FirebaseFirestore.getInstance()`, and Noor's `firebase.json` attaches rules without a database selector. Both point to the project's `(default)` Firestore database.
- Sakina's original scaffold selected a UUID-like named database ID. That would separate Sakina profile data from Noor's existing default database even though both clients use the same Firebase project.
- The integration branch now selects `(default)` explicitly for Sakina and changes its Firebase CLI config to target the default database.
- The integration branch merges Noor's installation/usage-event/admin rules with Sakina's per-user rules. Membership and payment paths remain denied to Android clients.
- This is source-level alignment, not a live Firebase inspection. The Firebase Console must still be checked to confirm the `noor-forever` default database is active and that production rules match the reviewed branch before any deployment.
- The Android Google services JSON is client configuration; it does not migrate Auth users, Firestore data, Storage objects, indexes, or rules.
- No Firestore rules have been deployed and no existing database contents have been modified.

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


## Confirmed feature-data mismatch and import policy

The Noor database stores user-owned data that Sakina does not currently model as equivalent Room entities:

| Noor legacy table | Meaning | Sakina equivalent found |
|---|---|---|
| `journal_entries` | Personal journal entries | None |
| `daily_wird_completions` | Per-day completion of named worship habits | Partial conceptual overlap with cloud `habitLogs`, but not a lossless mapping |
| `knowledge_bookmarks` | Saved knowledge article IDs | Cloud bookmarks exist, but article IDs and content identity have not been proven compatible |
| `quran_tafsir_cache` | Cached tafsir text and footnotes | Sakina `ayahs.tafsirAr` is part of its seeded/API corpus; no cache compatibility contract |

These records must not be copied into unrelated Sakina fields or silently discarded. The safe migration design is to retain the legacy database file and add an explicit, versioned import/archive layer. Only after the product defines where journal entries, completed wird items, saved knowledge IDs, and tafsir cache belong in Sakina should any data be transformed into active Sakina models. The legacy database must remain untouched after import; mark the import complete only after row counts and checksums are verified.

The old Noor release notes also confirm that the app supports backup/restore for reading progress, saved verses, favorites, khatmah progress, and journal notes. This reinforces that a package-level update alone is not data continuity.

## Preference mapping constraints

Sakina currently persists only these local preference concepts: Quran font enum, reciter enum, translation visibility, inline tafsir visibility, home-card visibility, Friday reminder, language fallback, and theme fallback.

Noor's legacy store contains additional values such as Quran reading position, bookmarked verses, favorite surahs and reciters, playback speed, dhikr counters, khatmah progress, prayer calculation/location preferences, reminder schedules, and overlay preferences. Several have no Sakina-local equivalent; some are already represented in Sakina's authenticated Firestore profile or cloud models. Do not map them into arbitrary DataStore keys. Define explicit destinations and validate enum/value conversions before importing. Do not import Noor lighting mode, font identity, text scale, Sepia appearance, or overlay styling into Sakina's design system.

## Decision

No Room/DataStore migration code is committed in this revision. A speculative importer would risk writing user history into the wrong model and creating a false migration-complete marker. The next implementation must first add Sakina-owned data models or a lossless legacy archive for the currently unsupported personal records, then build an idempotent importer with automated tests.

## Implemented: non-destructive legacy archive layer

The Sakina integration branch now contains `LegacyNoorArchive`, invoked asynchronously from `MainActivity` at startup.

- Reads the legacy `noor_al_abad.db` database in read-only mode and serializes all user tables, column names, row values, and SQLite value types.
- Reads the legacy `noor_preferences` DataStore and serializes every preference key with its original value type, including string sets.
- Stores the archive only under the app-private, device-local `noBackupFilesDir/noor-legacy-archive/` directory so this temporary migration snapshot is not added to Android cloud backup. No journal text, coordinates, or other personal values are written to logs.
- Writes a manifest with SHA-256 checksums for both snapshots, verifies the temporary archive, then finalizes it and records a version marker.
- Repeated startup is idempotent. If an existing archive fails checksum verification, the process stops and preserves both the original database and the failed archive for investigation.
- The legacy Room database is opened read-only and is never migrated, renamed, deleted, or overwritten.

A Robolectric test covers row preservation, source-file retention, repeated execution, and detection of a corrupted archive.

This is a preservation layer, not yet a transformation into Sakina's active domain models. Unsupported journal, daily-wird, bookmark, and tafsir records remain in the lossless archive until explicit Sakina models and user-facing restore paths are implemented.

## Firebase identity and telemetry comparison (source-verified)

A source review of the published Noor Android implementation and Sakina integration confirms an authentication behavior change:

- Noor's `NoorTelemetry` initializes the default Firebase app, uses the default `FirebaseAuth` instance for anonymous installation registration, and writes installation/usage telemetry to the default Firestore database. Optional Analytics and Crashlytics collection are disabled by default and gated by user consent. The installation record is keyed by the anonymous Firebase UID.
- Noor's account/membership email authentication is isolated in a secondary named Firebase app (`anasqor_account`), so it does not replace the default anonymous telemetry identity.
- Sakina's `CredentialAuthHelper` signs in with Google credentials through the default `FirebaseAuth` instance. It does not link an existing anonymous Noor UID to a Google account.
- Therefore the first Google sign-in in Sakina can replace the default anonymous Firebase session. It does not preserve the Noor anonymous installation UID, and the old telemetry installation document must not be treated as the user's personal profile.
- Noor's `firebase.json` points its Firestore rules deployment at `firebase/firestore.rules` (the default database target). Sakina's repository config explicitly selects database ID `ai-studio-android-ce328597-4459-4147-becc-83c43e6d3e8a`. These are not evidence of the same Firestore database. Do not deploy Sakina rules to Noor's default database or change the Sakina database ID until the Firebase Console confirms the intended database and the data owner approves a migration plan.

The confirmed change in authentication identity is intentional only if Sakina is expected to use Google accounts. Before enabling remote sync, decide whether the app should (a) keep an anonymous installation identity alongside Google user identity using a secondary FirebaseAuth instance, or (b) deliberately switch identity and treat old anonymous telemetry as installation-only data. In either case, do not attempt to merge anonymous installation records into a person profile without a documented ownership and consent model.


### Authentication gate compatibility fix

The Sakina main screen now treats a Firebase anonymous session as an installation identity, not as a completed user sign-in. This is required for Noor upgrades because Noor's telemetry may leave a default anonymous Firebase user in the app sandbox. When that session is present, Sakina displays its existing account sign-in screen; after the user signs in with Google, the authenticated account session is used by Sakina's user-data repository. The old anonymous telemetry UID is not silently promoted into a person account, and no remote telemetry document is rewritten by this UI gate.

The Google auto-sign-in helper was updated as well: it now short-circuits only for a non-anonymous Firebase user. An existing Noor anonymous installation session proceeds through Credential Manager so an eligible Google account can be selected; if auto-selection is unavailable, the explicit Google sign-in button remains available.
