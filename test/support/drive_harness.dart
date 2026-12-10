import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// أدوات قيادة الشاشات في الاختبارات.
///
/// قاعدة البيانات في التطبيق بتشتغل في عزلة، والـ widget tester بيستخدم ساعة
/// وهمية، فلو استنينا بـ pump بس الـ futures بتفضل معلّقة للأبد. الحل: كل شوية
/// بنسيب وقت حقيقي يعدي (runAsync) وبعدها بنرسم (pump) لحد ما الحاجة تظهر.

/// بتسيب وقت حقيقي يعدي وترسم كام مرة.
Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}

/// بتستنى لحد ما الشرط يتحقق، مع وقت حقيقي للشغل اللي في الخلفية.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  String reason = 'النتيجة',
  Duration timeout = const Duration(seconds: 20),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (condition()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
  if (condition()) return;
  throw TestFailure('استنينا $reason ومظهرتش في ${timeout.inSeconds} ثانية');
}

/// بتستنى لحد ما حاجة تظهر على الشاشة.
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) =>
    pumpUntil(
      tester,
      () => finder.evaluate().isNotEmpty,
      reason: finder.toString(),
      timeout: timeout,
    );

/// بتستنى لحد ما حاجة تختفي من الشاشة.
Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) =>
    pumpUntil(
      tester,
      () => finder.evaluate().isEmpty,
      reason: 'اختفاء $finder',
      timeout: timeout,
    );

/// بتدوس على حاجة، وبعدين بتستنى النتيجة اللي المفروض تظهر بعدها.
Future<void> tapAndWait(
  WidgetTester tester,
  Finder target, {
  Finder? until,
  Duration timeout = const Duration(seconds: 20),
}) async {
  await pumpUntilFound(tester, target, timeout: timeout);
  await tester.tap(target);
  await tester.pump();
  if (until != null) await pumpUntilFound(tester, until, timeout: timeout);
}

/// بتحفظ صورة من الشاشة كلها.
Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  final dir = Platform.environment['BASEET_CAPTURE_DIR'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    await Directory(dir).create(recursive: true);
    await File('$dir/$name.png').writeAsBytes(bytes);
    image.dispose();
  });
}
