# Sakeenah 2.0.22 (46)

## Update compatibility
- Keeps the existing Android application ID: `com.aistudio.nooralabad.qmrkzt`.
- Keeps the original Noor signing certificate and release verification.
- Raises Android `versionCode` to 46 and `versionName` to 2.0.22 for an in-place update.

## Included changes
- Removes the optional image-based Mushaf pages section and its standalone viewer.
- Preserves the offline Uthmani Quran text, tafsir, bookmarks, memorization progress, and ayah audio playback.
- Improves prayer-time fallback defaults and returns actionable diagnostic details when calculation fails.
- Synchronizes Android and Flutter version metadata and fixes the hybrid CI version assertion.

## Validation boundary
- CI build and unit tests do not replace physical-device acceptance.
- Verify prayer times, Qibla, ayah playback, full-surah queue playback, Google sign-in, Plus status, backup/restore, notifications, and in-app update behavior on a physical Android device.
- Do not merge or publish until the signed APK is verified and device checks pass.
