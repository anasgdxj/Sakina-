# Privacy Policy — Sakeenah

**Status: technical review draft; not a published or legally approved policy.**  
**Draft updated: 15 December 2026**

Do not publish this draft until all bracketed fields are completed, the final service configuration is verified, and the text has received legal review.

## 1. Responsible publisher and contact

- Legal name of the publisher/controller: [insert the responsible legal entity or developer name]
- Country and governing jurisdiction: [insert country and jurisdiction]
- Official privacy/support contact: [insert a monitored official contact channel]
- Intended age group: [define the intended age group and approach to minors' data]

This draft is not a valid contact channel or legal commitment until these fields are completed.

## 2. How the app works

Sakeenah is one Android application with a Flutter/Dart user interface and native Android services written in Kotlin. Guest use is available. Google sign-in is optional; a phone number or email registration is not required for guest features.

## 3. Data stored on the device

Depending on the features used, the app may store locally:
- Language, appearance, and app settings.
- Reading position and Quran bookmarks.
- Khatmah progress, tasbih count, adhkar progress, and favourite names.
- Journal entries and notes created by the user.
- Prayer city and calculation method, plus approximate coordinates the user explicitly chooses to retrieve.
- Recitation files the user chooses to download for offline playback.

This information is stored in the app's local storage. The current Flutter runtime does not upload the user's reading history, worship activity, journal entries, or Khatmah progress to Sakeenah servers.

## 4. Location, prayer times, and Qibla

- The app does not request location permission just by opening the app or checking notification permissions.
- Users can select a city manually without granting location permission.
- When the user taps Use my current location, the app requests approximate-location permission and makes a one-time request through Google Play services.
- Coordinates are used on-device to calculate prayer times and Qibla direction, and are stored locally for subsequent calculations and prayer-alarm scheduling.
- The app does not send these coordinates to Sakeenah servers and does not track location in the background.
- Google Play services may process location according to device settings, Google's terms, and Google's privacy policy.

Users can deny location permission and continue with manual city selection. They can refresh the saved location manually when needed.

## 5. Optional sign-in

When a user chooses Google sign-in, the app uses Google Credential Manager and Firebase Authentication to authenticate the account. Google and Firebase may process identity data needed for authentication, such as an account identifier, display name, profile image, and potentially the email address included in the identity-provider response. The Flutter interface displays the profile name and image; Google sign-in is not used to synchronize local worship activity in this release.

The app can be used as a guest without signing in. Signing out does not delete a Firebase Authentication account. A public account-deletion request route must be added before this policy is published.

## 6. External services and network connections

The app may contact the following services when the corresponding feature is used:
- Google Play services Location: to obtain approximate location after the user's request.
- Google Credential Manager, Firebase Authentication, and Firebase App Check: for optional authentication and app-request integrity checks.
- GitHub Releases API: to check for an official app update, and to download an update package when the user requests it.
- Islamic Network CDN at cdn.islamic.network: to stream or download Quran recitations.
- Tanzil at tanzil.net: the app opens the source website only when the user chooses to open the source link.

These providers may receive ordinary technical request data such as IP address and request metadata under their own policies. The current Flutter runtime does not send saved location coordinates, journal content, or reading history to Sakeenah servers.

No Google Analytics or Firebase Crashlytics initialization was found in the current runtime during this review. This must be rechecked whenever an SDK or service is added.

## 7. Backups and exports

- Automatic cloud backup, Android Auto Backup, and automatic app-data device transfer are disabled in the app configuration.
- The user can choose Export backup in the app and then select a destination using Android's document picker.
- The app does not upload the exported file to Sakeenah servers. If the user selects a cloud-storage provider in Android's document picker, that provider's terms apply after the file is saved there.
- Restore is performed after the user selects a file from the device or the storage provider they chose.

The backup contains only the data defined in the app's export schema and does not include the saved location coordinates.

## 8. Notifications, audio, and sensors

Prayer reminders are scheduled locally by Android using the saved city/coordinates and calculation method. The app uses device sensors to calculate Qibla direction and vibration when that feature is enabled. Quran recitations can be streamed online or played from files the user downloaded. These sensor readings and activities are not sent to Sakeenah servers in the current app flow.

## 9. Retention and deletion

- Local app data remains until the user clears app data or uninstalls the app. Removing the app does not delete backup files already exported elsewhere.
- Users must delete exported backup files themselves from the destination they selected.
- Users can sign out of Google in app settings, but signing out does not delete the authentication account.
- An official contact route and a Firebase account-deletion procedure must be published before Google sign-in is offered to the public.

## 10. Security and changes

The app uses HTTPS when communicating with the external services listed above where supported by those services. No storage or transmission method can be guaranteed completely risk-free. This policy will be updated if services or data practices change, with the revision date shown.

## 11. Items to complete before publication

1. Legal publisher name and governing jurisdiction.
2. A monitored official privacy contact and account-deletion route.
3. Intended age group and the policy for minors' data.
4. Local legal review, store-policy review, and the appropriate Data Safety declaration.
5. Recheck Firebase, Google App Check, update, and audio service configuration in the final release build.


## Sakeenah Plus payments

Sakeenah Plus is optional. Purchases are processed by Google Play or by the hosted checkout of our payment provider (Stripe); manual transfers are reviewed by us. The app never sees or stores your card number. We keep only your account ID, plan, expiry date and a payment reference needed to grant and support your membership. Activation codes are stored hashed. Membership status is cached on your device for up to 7 days for offline use.
