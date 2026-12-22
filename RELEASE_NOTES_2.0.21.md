# Sakeenah 2.0.21 (45)

## Update compatibility
- Keeps the existing Android application ID: `com.aistudio.nooralabad.qmrkzt`.
- Keeps the original Noor signing certificate; the release workflow verifies its SHA-1 and SHA-256 fingerprints before uploading APKs.
- Raises Android `versionCode` to 45 and `versionName` to 2.0.21 for in-place updates over build 43 and earlier.

## Included changes
- Restores the Sanctuary Light UX recovery work and dynamic floating-dock clearance across the remaining screens.
- Preserves safe legacy preference parsing and the device-time-zone fallback for prayer-time calculations.
- Adds immersive full-screen mode to the Mushaf page-image viewer.
- Retains the ayah audio generation-token and active-player identity guards against stale MediaPlayer callbacks.

## Validation boundary
- CI validation is not a substitute for physical-device acceptance.
- Before merging or publishing, verify ayah playback, full-surah queue playback, Mushaf page loading, zoom/full-screen behavior, prayer calculations, and app stability on a physical Android device.
- Do not install CI artifacts signed with a temporary key as updates over the existing Noor-compatible installation.
