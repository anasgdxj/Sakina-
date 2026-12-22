# Sakeenah 2.1.7 (55)

## Prayer-time display
- Displays prayer times and the next-prayer countdown with Western digits (0–9) in the Arabic home dashboard and observatory.
- Preserves Arabic prayer names and countdown units.
- Normalizes Arabic-Indic and Persian digits returned by platform services.
- Uses locale-independent Android time formatting so device language does not change prayer-time digits.

## Compatibility and preservation
- Keeps Android application ID `com.aistudio.nooralabad.qmrkzt`.
- Keeps the original Noor signing certificate and signing workflow.
- Keeps prayer calculations, city coordinates, calculation method, time-zone handling, reminders, Quran audio, and stored preferences unchanged.
- Uses `versionName 2.1.7` and `versionCode 55`, above 2.1.6 / 54.

## Validation
- Flutter unit and widget regressions cover Arabic-Indic/Persian input and Western-digit display.
- Kotlin unit test verifies formatting under an Arabic default locale.
- Production build checks package ID, version code, SHA-1/SHA-256 certificate fingerprints, and all three ABI APKs.
