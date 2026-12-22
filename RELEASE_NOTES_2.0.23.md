# Sakeenah 2.0.23 (47)

## Update compatibility
- Keeps Android application ID `com.aistudio.nooralabad.qmrkzt` and the original Noor signing certificate.
- Raises `versionCode` to 47 and `versionName` to 2.0.23 so this build can update the installed 2.0.22 app in place.

## Included changes
- Improves selected-chip label and checkmark contrast in dark mode across Settings, Quran Reader, Islamic Library, and Prayer/Qibla screens.
- Retains the image-based Mushaf section removal from 2.0.22 while preserving text Quran, ayah playback, tafsir, bookmarks and memorization.

## Validation boundary
- CI analysis, tests, Android build, APK package and signing checks must pass on the final PR head.
- Device acceptance remains required for prayer calculations, Qibla, ayah playback and queue playback, Google sign-in, Plus status, notifications, backup/restore, and update installation.
- No merge or public release is authorized by this change.
