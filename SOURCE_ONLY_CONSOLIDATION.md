# Sakeenah — consolidated source-only integration

**Branch:** `integration/ai-work-consolidated-source-only`  
**Source baseline:** `5ffbf5bf254a87486bb16aa9bb80dc7d210f3fc6`  
**Application ID:** `com.aistudio.nooralabad.qmrkzt`  
**Source version:** `2.1.13+61`  
**Delivery type:** source-only; no APK, AAB, tag, or public release is created by this branch.

## Architecture preserved

The active Android application is a hybrid:
- Flutter/Dart owns the user-facing reader, the three-world navigation, settings, habits, tasbih and personal library screens.
- Kotlin owns Android-native playback, notifications, permissions, background services, Room, DataStore, widgets and the Flutter method/event channels.
- Firebase remains the existing account/synchronization provider.

The work was integrated into these active paths. Unused Compose-only screens were not copied over the Flutter launcher path as if they were the visible application.

## Consolidated functionality

### Quran and offline reading
- Local Quran corpus, 114-surah index, offline seed data and multi-edition verse storage.
- Strict offline-cache validation: exact edition identifiers, verse numbering, global numbering, content completeness and aligned page/juz metadata.
- Atomic Room replacement after validation; incomplete or mismatched downloads leave the existing seed/cache intact.
- Quran reader and Mushaf page view, translations/tafsir, bookmarks and Hifz progress.
- Reciter selection, repeat settings, background playback service and offline audio download manager.
- New background recitation timer: elapsed-time timer and original-surah-end timer, with the latter waiting for the final repeat.
- New word-by-word ayah reveal that preserves the source string, Arabic diacritics, Quranic marks and whitespace.

### Prayer and notification behavior
- First-visit location request occurs after a complete fallback prayer schedule is available.
- Saved manual city and device-location choices are preserved if permission is denied.
- Native daily prayer alarms continue to be scheduled across days and device restarts.
- New quiet-hours policy handles daytime, overnight and all-day intervals.
- Prayer reminders bypass quiet hours only when the explicit prayer exemption is enabled; non-prayer reminders remain suppressed.

### Worship, habits and local data
- Personal adhkar, bookmarks, tasbih, smart haptics, floating adhkar overlay and widgets.
- Local habit journal, Hifz records, Khatmah progress and backup/restore repositories.
- Smart Khatmah planner is now connected to the active Habits screen; it reads existing local Quran-page logs, stores its target locally and supports 7/15/30/60-day pacing.
- The Adhkar/Tasbih mobile layout uses shared navigation clearance and wraps controls on narrow displays.

### Visual and platform foundation
- Existing Sanctuary Light / V3 Flutter theme tokens and three-world navigation are retained.
- Arabic font, RTL/LTR support, dynamic day/night palettes and Android-native settings remain on the active path.
- Existing Firebase, Room schema, user identity, package ID and production signing configuration are not intentionally changed by this source-only branch.

## Test coverage present in source

The branch contains or extends coverage for:
- Base Robolectric suite (11 cases) and Kotlin unit suite (9 cases).
- Quran cache integrity and edition identity.
- Recitation timer boundaries (3 cases).
- Quiet-hours boundaries and prayer-only exemption (3 cases).
- Database preservation on an unsupported future Room version.
- Ayah reveal ordering, whitespace, diacritics, odd-word and single-word endings (2 cases).
- Khatmah planner, local journal, backup/restore and Adhkar/Tasbih layout tests.

**These tests are source files, not a claim that the new branch has passed a build or test run.** No CI build was dispatched for this branch because the requested deliverable is source only.

## Source recovery note

The original local `Sakina-57.bundle` archive was not available in the active file workspace during this consolidation. The `Sakina-57-results.json` manifest and existing GitHub feature branches were available and were used as the feature/test requirements. Therefore this branch consolidates the documented behavior into the active Flutter/Kotlin architecture; it does not claim a byte-for-byte import of the unavailable 23-commit local bundle.

## Rollout safety

- This branch is not included in the push-branch filters of the APK release or hybrid Android build workflows.
- No `workflow_dispatch`, tag, GitHub Release, APK or AAB is created here.
- `main`, `release/sakeenah-2.1`, and the existing draft PR remain untouched.
- Review and run the test suite as a separate step before any merge or release decision.
