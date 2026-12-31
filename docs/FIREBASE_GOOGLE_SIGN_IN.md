# إعداد Google Sign-In لتطبيق سَكِينَة

- Firebase project: noor-forever
- Android application ID: com.aistudio.nooralabad.qmrkzt
- Signing certificate SHA-1: 67:FD:CF:A6:F4:5C:04:7C:AD:84:CC:06:5A:D6:0E:09:B2:CA:CF:C8
- Signing certificate SHA-256: 7D:C1:55:20:EB:45:A1:43:BD:FA:A2:F2:BC:21:37:70:42:2E:56:ED:5E:8A:DE:C8:AA:91:CB:7D:41:7E:3A:F1

The current app/google-services.json contains a Web OAuth client (type 3), but no Android OAuth client (type 1). The JSON alone also cannot confirm whether the Google provider is enabled in Firebase Authentication.

To finish the server-side setup:
1. In Firebase Console, open Project settings, select the Android app with the package ID above, and add the SHA-1 fingerprint.
2. In Authentication > Sign-in method, enable Google and save.
3. Download the refreshed google-services.json for this Android app and replace app/google-services.json.
4. Verify that the refreshed JSON contains the Web OAuth client and the Android OAuth client associated with the same package and certificate.

Do not invent or manually guess an OAuth client ID. The Google provider and Android certificate registration must be updated in the Firebase project itself; these project-level settings cannot be changed by editing GitHub source files alone.
