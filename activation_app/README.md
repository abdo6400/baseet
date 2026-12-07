# أكواد التفعيل - بسيط

برنامج صغير لصاحب بسيط: بتحط فيه كود الجهاز اللي على شاشة التفعيل،
وبيطلعلك كود التفعيل اللي تبعته للمحل. شغال أوفلاين تمامًا.

## المفتاح

أول مرة تفتح البرنامج، بيولّد مفتاح Ed25519 على الموبايل نفسه، والسر
بيتحفظ مشفّر في `flutter_secure_storage` (Keystore) ومابيطلعش من الجهاز
أبدًا. البرنامج بيعرض المفتاح العام مرة واحدة مع زرار نسخ، وبيتحط في
`lib/features/licensing/domain/services/activation_public_key.dart` في بسيط.

لو الموبايل ضاع من غير نسخة، الأكواد الجديدة مش هتتعمل للنسخ اللي اتباعت.
المفتاح العام بيتعرض تاني من زرار «المفتاح العام» تحت الشاشة.

## الصيغة

نفس صيغة `lib/features/licensing/domain/services/activation_code.dart`:

```
base32( كود الجهاز ٨ حروف + توقيع Ed25519 على "baseet1|<كود الجهاز>" )
```

١١٦ حرف، وبتتعرض مجموعات ٤ حروف بينهم شرطات. الكود اللي بيطلع من هنا
اتأكد إنه بيعدّي على `ActivationVerifier` بتاع بسيط، وإنه مطابق حرف بحرف
للي `tool/activation_tool.dart` بيطلعه من نفس البذرة.

## البناء

```
cd activation_app
flutter pub get
flutter build apk --release
```

الـAPK بيطلع في `build/app/outputs/flutter-apk/app-release.apk`.
من غير `android/key.properties` بيتبني بمفتاح التطوير، وده كفاية للتركيب
على الموبايل. لو عايز مفتاح إصدار، نفس طريقة بسيط في
`.github/workflows/android-apk.yml`.

## التستات

```
flutter test
```

فيهم لقطات شاشة بتتحفظ في `/downloads` لما تشغّل `test/screen_capture_test.dart`.
