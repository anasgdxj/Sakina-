# سكينة 2.1.18

## إصلاح تضمين إضافة التفضيلات

- إضافة `shared_preferences_android 2.4.28` كاعتماد مباشر لوحدة Flutter المضمّنة، بدلاً من الاعتماد على حل الاعتمادات المتعدية وحده.
- فحص `.flutter-plugins-dependencies` بعد `flutter pub get` والتأكد من ظهور إضافة Android.
- فحص `GeneratedPluginRegistrant.java` والتأكد من أنه يسجل `SharedPreferencesPlugin` قبل بناء Android.
- إضافة فحص DEX إلى مسار الإصدار؛ يرفض أي APK لا يحتوي تعريف الصنف الفعلي `io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin` داخل ملفات DEX لكل معمارية.
- الإبقاء على حزمة Android وتوقيع نور الأصليين وعلى إصلاحات صفحات العبادة السابقة.

**Package:** `com.aistudio.nooralabad.qmrkzt`

**Version:** `2.1.18` (`versionCode 66`)

أكد المستخدم بعد تثبيت `2.1.18 (66)` على جهازه أن وظائف التطبيق والأقسام التي كانت تتعذر سابقاً تعمل بصورة سليمة. ويظل فحص DEX لكل ABI ضمن CI شرطاً ثابتاً حتى لا يعود غياب `SharedPreferencesPlugin` في أي بناء لاحق.
