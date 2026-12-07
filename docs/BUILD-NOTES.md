# ملاحظات البناء (Build notes)

كل اللي اتعلمناه عن بناء بسيط، عشان ما نعيدش نفس المحاولات من الأول.

## بيئة التطوير هنا (الصندوق اللي بيشغّل الوكيل)

- الذاكرة الكلية **1 جيجا**. بناء أندرويد محليًا **مش ممكن**: نواة النظام بتقتل
  عملية Gradle (OOM) أثناء تجميع Kotlin للمكتبات.
  الدليل: `dmesg` بيقول
  `Out of memory: Killed process (java) total-vm:3219600kB, anon-rss:691820kB`.
  جرّبنا `-Xmx8g` و `-Xmx3g` و `-Xmx1536m` و `--no-daemon` — نفس النتيجة.
- العمليات اللي بتشتغل في الخلفية بتتقتل أول ما أمر الشِل يرجّع، فمينفعش تسيب
  `flutter build` شغال بين نداءين. كل محاولة عندها أقل من دقيقتين.
- **الحل**: البناء على GitHub Actions (رَنر بـ 7 جيجا)، وبعدين تنزيل الـ artifact.

## متطلبات بناء أندرويد (اتظبطت خلاص)

1. `compileSdk = 37` في `android/app/build.gradle.kts` —
   `flutter_local_notifications` بيفرضها (كانت 35 الافتراضي).
2. تفعيل **core library desugaring** + `desugar_jdk_libs:2.1.4` — نفس المكتبة
   بتطلبه.
3. JDK 17 (Flutter 3.50 و AGP مش بيقبلوا 11).

## التوقيع (Signing)

- المفتاح: `baseet-release-v2.p12` (PKCS12, RSA 2048, صلاحية 10000 يوم,
  alias `baseet`, package `com.ama.baseet`). **مش في الريبو.**
- `android/key.properties` بيقراه Gradle لو موجود، و`android/.gitignore`
  بيتجاهله هو و `*.jks`/`*.p12`. لو مش موجود، البناء بيستخدم مفتاح التطوير
  (فقط للاختبار، مش للتسليم).
- الباسورد في خزنة المستخدم باسم
  "baseet android keystore v2 (release signing)".
- لو حبيت توقّع APK جاهز (بدل ما تعيد البناء):
  ```bash
  zip -d app-release.apk 'META-INF/*'
  zipalign -p -f 4 in.apk out.apk
  apksigner sign --ks baseet-release-v2.p12 --ks-key-alias baseet \
      --ks-pass file:pass.txt --key-pass file:pass.txt --out signed.apk out.apk
  apksigner verify --print-certs signed.apk
  ```
- أسماء أسرار الريبو لو رجعنا للتوقيع في CI:
  `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

## التسليم

- مثبّت ويندوز: من `Windows test installer` artifact (`Baseet-Windows-Installer`)،
  وبعدين كـ asset في GitHub Release.
- واتساب مش بينقل `.exe` ولا `.apk`، فالتسليم دايمًا لينك Release عام.
- الـ Release مايتحطش فيه أي حاجة سرية (مفتاح، `key.properties`، base64).

## اختبارات

- `flutter test test/data test/domain test/architecture` — 38 اختبار، كلهم أخضر.
- اختبارات الواجهة القديمة (`test/presentation/screens_capture_test.dart`)
  بتفشل بعد إعادة التصميم، ومحتاجة إعادة كتابة. مؤقتًا مش في CI.
