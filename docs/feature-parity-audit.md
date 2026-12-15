# Sakeenah feature-parity audit

Audit basis: the active Flutter/Kotlin branch and the Noor Al-Abad source repository were compared by source-file inventory on 2026-12-15. This is a source-level migration audit, not a device-acceptance result.

## Migrated into the active Flutter experience

| Noor feature/source | Sakeenah implementation | Status |
|---|---|---|
| Quran sanctuary and reader | `flutter_app/lib/ui/screens/quran_reader_screen.dart`, `quran_asset_repository.dart` | Ported; bundled Tanzil text contains 114 surahs / 6,236 ayahs and has integrity tests. Verify all reader actions and audio on device. |
| Quran tafsir and reader tools | `quran_tafsir_repository.dart`, Quran reader | Ported in the reader flow; verify source coverage and navigation. |
| Quran audio / media bar | Kotlin playback service + Flutter native bridge and reader | Ported; background lifecycle, focus, downloads, offline playback and headset behavior still require device acceptance. |
| Prayer and Qibla | `prayer_qibla_screen.dart` + Kotlin prayer/sensor services | Ported; calculation, reminders, location and sensor need device acceptance. |
| Morning/evening and curated adhkar | `adhkar_tasbih_screen.dart`, library catalogue | Core flow ported; compare all legacy categories, counts, citations and custom entries before parity sign-off. |
| Dhikr sphere / tasbih | `adhkar_tasbih_screen.dart` + native quick-tasbih widget | Partial: counter and quick widget exist; do not assume visual/interaction parity with the original Dhikr Sphere. |
| Asma Allah | Islamic Library tab in `islamic_library_screen.dart` | Ported with 99-entry validated catalogue, search, categories and favorites. |
| Khatmah orbit | Islamic Library Khatmah tab | Ported as a Juz/plan tracker; visual and workflow parity with the original orbit screen not yet established. |
| Knowledge hub | Islamic Library knowledge tab | Ported using validated catalogue; verify all original content and flows. |
| Daily Wird | Islamic Library daily-wird tab | Ported; verify reminders and completion history against original. |
| Journal / Wird diary | Islamic Library journal tab + `local_journal_repository.dart` | Ported locally; verify export/restore and legacy backup compatibility. |
| Lunar / Hijri calendar | Islamic Library Hijri tab + Kotlin Hijri engine | A full in-app tab exists; dashboard summary alone is not the full implementation. Verify month navigation, dates and events against the legacy screen. |
| Share-card designer | `share_card_designer_screen.dart` | Screen exists; verify image export/share on device. |
| Assistant and habits | `assistant_screen.dart`, `habits_screen.dart` | Present in Flutter; verify data, network and guest-mode behavior. |
| In-app floating tasbih | Flutter shell overlay | Present only inside Sakeenah screens; it is not the legacy system-wide floating adhkar overlay. |
| Launcher shortcuts | Flutter/Kotlin shortcut bridge | A destination bridge exists; verify that every intended legacy shortcut is registered and routes correctly. |

## Remaining feature-parity work

1. **System-wide floating adhkar overlay** — the legacy `FloatingAthkarOverlayService` and its permission/lifecycle behavior are not equivalent to the in-app floating tasbih. Port only with explicit user activation, clear Android overlay permission disclosure, safe stop controls, and lifecycle tests.
2. **Quran home-screen widget** — legacy Quran widget has not been ported to the active Flutter host.
3. **Adhkar home-screen widget** — legacy adhkar widget has not been ported to the active Flutter host.
4. **App icon switching** — legacy `AppIconSwitchManager` is not present in the active Flutter/Kotlin feature path.
5. **Khushu / Mihrab focus experience** — no dedicated Flutter screen equivalent has been identified.
6. **ANASQOR Plus / membership** — legacy membership client and screen are not yet integrated into the active Flutter experience. Preserve guest use and optional Google sign-in; do not introduce phone/email registration as a requirement.
7. **Dhikr Sphere parity** — compare the original sphere's gestures, haptics, counters and reset semantics with the current tasbih screen and port the missing behavior.
8. **Shortcut parity** — verify all legacy static/dynamic shortcut destinations, labels and deep-link behavior on supported launchers.

## Release and acceptance gates

- Keep the package ID and original signing certificate unchanged.
- Keep `main` untouched; work only on `feature/production-readiness-20261215` until review.
- For each port: implement real behavior, add unit/widget tests, run Flutter analysis/tests and Android Kotlin tests, then inspect the built APK.
- Physical acceptance remains mandatory for audio/background playback, alarms/reboot/timezone, sensors, overlay permission, widgets, app icon changes, Google sign-in, backup/restore and APK update.
- Do not call the app feature-complete or production-ready until every included legacy feature has a mapped implementation and passed acceptance test, and privacy/distribution blockers are cleared.
