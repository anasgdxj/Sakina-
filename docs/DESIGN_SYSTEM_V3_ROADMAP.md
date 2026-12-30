# Sakeenah Design System v3 — Complete Screen Redesign Roadmap

## Direction (Confirmed by Owner)
1. **Visual identity:** Evolved Sanctuary Light («ضوء المحراب» المطوّرة) — warm ivory canvas (`#FAF7F2`), soft parchment containers (`#F2ECE2`), calm terracotta/clay (`#8C4E38`), deep sanctuary emerald (`#1C594B`), muted antique gold (`#B5924C`), softer radii (`14/16/22/28`), and WCAG AA+ contrast in both light and dark modes (including selected chips & checkmarks).
2. **Navigation:** Switch from floating orbital dock to a fixed, wider, classic bottom navigation bar (`SanctuaryBottomNavBar`), eliminating floating-dock overlap across all screens and snackbars.

## Phased Rollout (Targeting `release/sakeenah-2.1`)

### Phase 1 — Foundation (This PR)
- `flutter_app/lib/core/theme/sanctuary_v3_tokens.dart` (`SanctuaryV3Palette`, `SanctuaryV3Space`, `SanctuaryV3Radii`, `SanctuaryV3Motion`, `sanctuaryContrastRatio`, accessible `ChipThemeData`).
- `flutter_app/lib/ui/widgets/sanctuary_bottom_nav.dart` (fixed classic RTL `SanctuaryBottomNavBar`).
- `flutter_app/test/sanctuary_v3_design_test.dart` (WCAG AA/AAA contrast checks + RTL narrow-screen widget tests).

### Phase 2 — App Shell & Core Navigation <text>completed in source</text>
- `sakeenah_shell.dart` uses `SanctuaryBottomNavBar`, wires `SanctuaryV3Palette.toThemeData()`, and preserves prayer DataStore fallback & lifecycle hooks.
- All top-level scrollable screens now use the shared `sanctuaryDockBottomPadding(context)` rule. Phone layouts reserve 16 px of breathing room above the fixed bar; wide layouts use the side-rail tail. The previous 144 px workaround has been removed.

### Phase 3 — Primary Daily Screens
1. **Home Dashboard** (`home_dashboard_screen.dart`): calm hero prayer card (Western digits, crisp countdown bar), daily ayah card, quick-access tiles grid, unified `SanctuaryStateCard` for offline/retry states.
2. **Quran Reader & Mushaf** (`quran_reader_screen.dart`, `quran_reader_view.dart`, `quran_reader_actions.dart`, `quran_mushaf_view.dart`): compact single-row header so bismillah/ayahs appear higher on screen, clean surah/reciter controls, clear play/queue/download bar, preserved immersive full-screen Mushaf.
3. **Prayer & Qibla** (`prayer_qibla_screen.dart`): elevated compass dial with `formatQiblaBearing`, calm prayer schedule table with active-prayer highlight, inline error banner instead of overlapping SnackBar.
4. **Adhkar & Tasbih** (`adhkar_tasbih_screen.dart`, `adhkar_tasbih_view.dart`, `adhkar_tasbih_personal.dart`, `adhkar_tasbih_overlay.dart`): refined tasbih sphere, high-contrast category chips, organized collapsible overlay controls.

### Phase 4 — Content, Hubs & Secondary Screens
5. **Observatory & Sakinah Hub** (`observatory_sakinah_hub_screen.dart`): fix orphaned labels, balanced two-line titles, consistent section icons.
6. **Islamic Library** (`islamic_library_screen.dart`, `islamic_library_asma_views.dart`, `islamic_library_content_views.dart`, `islamic_library_personal_views.dart`): consistent card grid, high-contrast filter chips, clean typography.
7. **Habits** (`habits_screen.dart`): clear streak indicators and uncluttered daily checklist cards.
8. **Assistant** (`assistant_screen.dart`): clean message bubbles, calm prompt chips, sticky input bar above keyboard.
9. **Settings** (`settings_screen.dart`): clean Arabic user-facing copy (remove internal design labels), full non-truncated theme selector, accessible language chips.
10. **Plus & Advanced Features** (`plus_screen.dart`, `advanced_features_screen.dart`): unified brand naming, clean formatted plan feature lists (no raw Map strings), balanced button wrapping.
11. **More Hub & Share Card Designer** (`more_hub_screen.dart`, `share_card_designer_screen.dart`): aligned list rows and clean export preview.

## Safety Invariants
- Keep `applicationId = com.aistudio.nooralabad.qmrkzt`, signing workflow, and original certificate untouched.
- Keep `QuranAudioPlayer.kt` (`AtomicLong` generation token), `QuranPlaybackService.kt`, and DataStore prayer fallback intact.
- Run Flutter analysis, widget/unit tests, Android host build, and Firestore tests on every PR before merging.
