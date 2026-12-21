# Sakeenah Redesign & Bug-Fix Handoff (post v2.0.19)

This branch adds a **zero-conflict, self-contained Sanctuary Light UI foundation** without touching any existing screen, signing config, or release workflow.

## Preserved Identity & Signing (DO NOT CHANGE)
- `applicationId`: `com.aistudio.nooralabad.qmrkzt`
- Release & signature verification workflow: `.github/workflows/noor-compatible-release.yml`
- Base release on `integration/sanctuary-light-20261216`: **v2.0.19 (`versionCode = 43`)** at commit `3f3dff74`
- Any next release MUST bump `versionCode` above `43` (e.g., `2.0.20+44`) in:
  - `app/build.gradle.kts`
  - `flutter_app/pubspec.yaml`
  - `.github/workflows/noor-compatible-release.yml`

## Added Reusable Foundation Widgets
1. `flutter_app/lib/ui/widgets/sanctuary_dock_clearance.dart`
   - `sanctuaryDockBottomPadding(context)` — `MediaQuery.viewPaddingOf(context).bottom + 144`
   - `sanctuaryScreenListPadding(context)` — consistent directional padding for top-level scrollable screens
   - `SanctuaryDockBottomSpacer` — bottom spacer for `Column` / `Sliver` layouts
2. `flutter_app/lib/ui/widgets/sanctuary_state_card.dart`
   - `SanctuaryStateCard.loading`, `.error`, and `.empty` with accessible live-region semantics, optional diagnostic line, and retry/secondary actions
3. `flutter_app/lib/ui/widgets/sanctuary_section_card.dart`
   - `SanctuaryCollapsibleSection` — clean `ExpansionTile` wrapper for grouping secondary controls
   - `SanctuaryPickerTrigger` — full-width RTL-safe trigger button for searchable bottom-sheet pickers

## Next Steps for Integration (ChatGPT / Codex / Developer)
1. **Rebase PR #7 (`fix/ux-recovery-20261216`) onto `integration/sanctuary-light-20261216` (`3f3dff74`):**
   - In `flutter_app/lib/ui/screens/sakeenah_shell.dart`:
     - **KEEP** all prayer recovery logic from commit `c3d20b10` (safe `num`/`String` preference parsing, permission-error isolation, device timezone fallback retry).
     - **MERGE** only the UI state flags from PR #7 (`_homePrayerLoading`, `_homePrayerError`, retry callback).
2. **Replace fixed bottom padding & inline fallbacks with the new helpers in the remaining screens:**
   - `flutter_app/lib/ui/screens/islamic_library_screen.dart` (~77.5 KB)
   - `flutter_app/lib/ui/screens/settings_screen.dart` (~25.8 KB)
   - `flutter_app/lib/ui/screens/habits_screen.dart` (~12.8 KB)
   - `flutter_app/lib/ui/screens/assistant_screen.dart` (~20.4 KB)
   - `flutter_app/lib/ui/screens/more_hub_screen.dart` (~6.7 KB)
   - `flutter_app/lib/ui/screens/share_card_designer_screen.dart` (~12.5 KB)
3. **Refactor largest screens incrementally:**
   - Split `islamic_library_screen.dart`, `quran_reader_screen.dart`, and `adhkar_tasbih_screen.dart` into smaller feature widgets while keeping existing state keys and native bridge contracts untouched.
4. **Verify before release:**
   - Wait for all 3 CI jobs to pass (`Flutter analysis, tests, and Android host build`, `Validate Firestore access rules`, `Build and verify signed APK`).
   - Do not merge to `main` or publish without explicit approval and on-device smoke checks (prayer times/notifications, Qibla, Plus/cloud sync, backup/restore, updater).
