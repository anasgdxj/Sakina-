# Sakeenah feature-parity audit

Audit basis: source-level comparison of the active Flutter/Kotlin branch with the Noor Al-Abad Android source. This is a migration record, not a physical-device acceptance report.

## Ported into the active Flutter experience

| Noor feature | Sakeenah implementation | What remains to verify |
|---|---|---|
| Quran home-screen widget | Native `QuranHomeWidgetProvider`, reading position shared from Flutter preferences; launcher pin request and refresh bridge | Pin, click, resize and update on a physical launcher. |
| Adhkar home-screen widget | Native `AdhkarHomeWidgetProvider`, offline curated remembrance rotation and private Next receiver | Pin, click and refresh on a physical launcher. |
| System-wide floating adhkar overlay | User-started native WindowManager overlay, explicit overlay permission, drag/tap and ongoing notification with Stop action | Permission flow, foreground-service policy and stop behavior on Android 14+. |
| Launcher icon switching | Three activity aliases (classic, night, star) plus native PackageManager manager | Verify icon refresh on common launchers. |
| Mihrab / Khushu | Flutter focus-session timer with selectable lengths and persisted wall-clock deadline | Verify timer restoration after process death/backgrounding. |
| ANASQOR Plus | Reads public plans and optional signed-in membership status with existing Firebase session; no email/phone signup or checkout flow is added | Confirm the configured legacy API endpoint and current server response shape. |
| Dhikr Sphere | Dedicated circular progress sphere with animation, ring and shared tasbih counter/haptics | Verify device haptics and tactile behavior. |
| Legacy shortcut routing | Existing five Android shortcuts preserved; old Quran, tasbih and morning/evening route IDs accepted by Flutter | Tap each shortcut from an actual launcher. |

## Other migrated functionality

- Quran reader, all 114 surahs / 6,236 ayahs, search, bookmarks, tafsir and audio controls.
- Prayer times, Qibla, local location selection and reminders.
- Curated and personal adhkar, favorites, custom counters and tasbih.
- Asma Allah, Khatmah tracker, Islamic knowledge, daily wird, journal and Hijri calendar tabs.
- Assistant, habits, share-card designer, optional Google sign-in, guest mode, manual backup/restore and ABI-aware updater.
- Native quick-tasbih widget.

## Acceptance and release gates

1. Physical Android tests for Quran and adhkar widgets, including pinning, resize, click routing, language and refresh.
2. Overlay permission flow, explicit start/stop, notification stop action, drag/tap and Android 14+ foreground-service behavior.
3. Icon alias changes and launcher cache refresh.
4. Khushu timer persistence after screen lock, app background and process recreation.
5. Verify ANASQOR Plus plans/membership endpoint and response, token acceptance and privacy. Payment remains unavailable unless server and separately reviewed checkout flow are enabled.
6. Run CI on exact candidate and install signed APK over 2.0.7 without clearing app data.
7. Keep `main` untouched; do not publish until device tests and privacy/distribution blockers are cleared.
