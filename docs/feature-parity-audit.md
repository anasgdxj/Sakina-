# Noor Al-Abad → Sakeenah feature parity audit

Audit date: 2026-12-27 (updated with Quran-cache integrity checks). This is a source-level audit of the active Flutter/Kotlin branch compared with the original Noor Al-Abad repository. Source presence is not proof of runtime acceptance.

## Eight feature groups requested for migration

| Feature | Current Sakeenah implementation | Status / remaining parity |
|---|---|---|
| 1. System floating adhkar | Kotlin `FloatingAdhkarOverlayService`; loads the same 44-entry Flutter `dhikr_presets.json` catalogue through the embedded Flutter asset bundle; MethodChannel permission/start/stop/status; foreground notification with stop action; persisted last dhikr index and drag position; bounded width and up to 14 text lines. | Catalogue integration and local state restoration implemented. Robolectric parser tests cover order, empty/malformed data and multiline text; transient download of Android's instrumented SDK remains an external CI dependency. Runtime permission/lifecycle, launcher overlay appearance and long-text acceptance still require a physical-device test. Must remain explicitly user-started. |
| 2. Quran home-screen widget | `QuranHomeWidgetProvider`, `widget_quran_home.xml`, manifest receiver, Flutter reading-position keys, refresh after saving the last read ayah, add-widget request from Advanced Features. | Integrated baseline. Verify the actual launcher pin flow, long text/RTL layout and reading-position refresh on device. |
| 3. Adhkar home-screen widget | `AdhkarHomeWidgetProvider`, private `AdhkarWidgetActionReceiver`, `widget_adhkar_home.xml`, manifest registration, next-action rotation, add-widget request from Advanced Features. Uses the same 44-entry `dhikr_presets.json` catalogue and citations as the Flutter app and floating overlay; preserves only existing transliterations, otherwise displays verified Arabic text. | Full bundled catalogue rotation and citation display implemented; layout expanded for longer Arabic entries and wraparound test now derives the catalogue length. Favorites/custom adhkar and actual launcher resize/render checks remain outstanding. |
| 4. App icon switching | `SakeenahAppIconManager`, launcher aliases in AndroidManifest, Flutter bridge and Advanced Features UI. | Fixed a package-name resolution defect: aliases are now qualified using the installed application ID rather than the Kotlin namespace. Tests added for classic/night switching and invalid style. Actual launcher refresh still needs device test. |
| 5. Khushu / Mihrab focus | `KhushuExperiencePanel` embedded in Advanced Features; saved focus timer, pause/resume, session count, dimming, verse reflections and ambient sound controls. | Integrated focus experience, but not equivalent to Android Do Not Disturb / system interruption control. No DND permission is requested. Validate timer restoration, audio behavior and screen lifecycle on device. |
| 6. Sakeenah Plus | Dedicated Flutter Plus screen (plans, payment-method picker, redeem code, manual transfer, restore) backed by Kotlin `plus` package: server-verified membership with 7-day offline grace, Google Play Billing (Play-installed builds only), hosted checkout (other installs), activation codes. | Implemented, pending provider configuration and device acceptance. Every grant is decided by the Eternal-Light- backend (migration 0006 + secrets required); channels the server reports as disabled are hidden. Real Play test purchase, checkout return flow and Google sign-in must be verified on a device before public release. |
| 7. Dhikr Sphere / tasbih parity | `DhikrSphere` is used by `AdhkarTasbihScreen`; animated progress ring, shared counter, tactile/haptic action, custom adhkar and favorites; native Tasbih widget also syncs the same local count. | Core sphere/counter integrated. Compare legacy gestures, visual states, haptics, targets and completion behavior; device acceptance required. |
| 8. Launcher shortcuts | Kotlin dynamic shortcuts for Quran, tasbih, morning adhkar, evening adhkar and prayer; native event/intent bridge; Flutter routes also recognize legacy destinations and assistant/habits/khushu/plus. | Integrated baseline. Validate cold-start and warm-start routing on common Android launchers; legacy routes for every destination should be checked against the original app. |

## Corrective work in this migration pass

- Fixed the launcher alias component names to use `context.packageName`, matching the final Android manifest's application ID (`com.aistudio.nooralabad.qmrkzt`) rather than the Kotlin namespace (`com.example`).
- Added Robolectric tests for icon alias selection, classic restoration, and invalid style rejection.
- Added Robolectric tests for adhkar widget next rotation, wraparound, invalid action isolation, private receiver visibility and Quran/adhkar widget manifest registration.
- Fixed a Dart collection syntax error in `advanced_features_screen.dart` that caused `flutter analyze` to fail before Flutter tests and the Android host build could run.
- Integrated the Android floating overlay and home-screen adhkar widget with the embedded Flutter 44-item adhkar catalogue, including source citations; persisted the overlay's current entry and screen position, normalized escaped line breaks, and improved long-text rendering in both surfaces.
- Added `FloatingAdhkarCatalogTest` coverage for entry order, empty/malformed catalogue behavior and multiline Arabic content.
- Added first-visit Prayer & Qibla tests for fallback-before-permission ordering, one-time prompt behavior after denial, manual-city preservation, device-coordinate application, and withholding the prompt when the fallback schedule is incomplete.
- Hardened Quran offline downloads: preserve edition identifiers in DTO decoding, require the exact Uthmani/Muyassar/English Sahih/Turkish Diyanet editions, verify verse/global numbering and aligned page/juz metadata, and atomically replace cached surahs only after validation. Partial seed rows remain readable but never count as complete offline copies.
- Moved the first-visit prompt marker to after successful calculation of the complete six-entry prayer schedule.
- Replaced the old 144 px phone dock clearance across the scrollable screens, including Adhkar & Tasbih, with the shared 16 px phone breathing-room helper; the fixed `Scaffold.bottomNavigationBar` owns the safe area, while wide layouts keep a side-rail tail. Added a screen-level widget test to keep the Adhkar screen aligned.
- The 2.1.10 (58) production release on commit `fe08d447` passed original signing-certificate/package/version checks for all ABIs. The hybrid validation on that head passed Flutter analysis/tests and Firestore, and compiled the Android host, but six Robolectric class setups failed because the Android 15 instrumented SDK artifact could not be fetched from Maven. The next candidate caches the Robolectric artifact and retries that specific transient fetch failure.

## Verification status

- The active Flutter location flow has automated coverage for first visit, denied permission, repeat navigation, saved manual city, approved device coordinates and incomplete fallback schedule.
- On the 2.1.10 (58) candidate, Flutter analysis/tests and Firestore security rules passed. The signed release build passed original certificate, package and version verification for all three ABIs.
- The same hybrid run compiled the Android host but six Robolectric test class setups could not retrieve `android-all-instrumented:15-robolectric-13954326-i7` from Maven. The 2.1.11 candidate adds caching and retries for this external artifact fetch; it must pass before merge.
- No physical Android launcher, overlay, sensor, DND, purchase or installer acceptance has been performed by CI.
- No feature is certified fully equivalent to Noor until its parity items above pass acceptance.

## Release gates

1. Pass Flutter analysis/tests, Kotlin unit tests, Android host build, release signing and Firestore rules tests on the same final commit.
2. Install the final APK over the previously installed Sakeenah build without uninstalling or clearing app data.
3. Test both widgets, floating overlay permission and stop control, icon switching, Dhikr Sphere/haptics, shortcuts, Khushu timer/audio, Quran/audio, Google sign-in and guest mode on a physical Android device.
4. Do not announce paid Plus publicly until the backend migration/secrets are deployed, Play products exist, and a real test purchase + restore pass on a device.
5. Complete legal publisher identity, privacy contact, policy publication and store Data Safety disclosures before public distribution.
6. Keep `main` untouched and do not publish a public release until the user accepts the physical-device tests and all release gates pass.
