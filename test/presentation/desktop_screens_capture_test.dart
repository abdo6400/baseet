import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// يفتح التطبيق الحقيقي (نفس الـ DI ونفس قاعدة البيانات) وبيصور كل شاشة أساسية
/// على مقاس موبايل ومقاس ويندوز. الصور بتتحفظ في BASEET_CAPTURE_DIR.
/// مؤشرات التحميل بتلف على طول، فـ pumpAndSettle بيقف؛ بنقدّم الوقت يدويًا.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // في الاختبار مفيش plugins، فبندّي مسار مؤقت بدل path_provider الحقيقي.
    final tempDir = Directory.systemTemp.createTempSync('baseet_test').path;
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => tempDir);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await initLocator();
    // بنحمّل خطوط كل اللوحات عشان المقارنة تبان بخطها الحقيقي.
    for (final (family, paths) in [
      (
        'IBM Plex Sans Arabic',
        [
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
        ],
      ),
      (
        'Almarai',
        [
          'assets/fonts/almarai/Almarai-Regular.ttf',
          'assets/fonts/almarai/Almarai-Bold.ttf',
        ],
      ),
      (
        'Tajawal',
        [
          'assets/fonts/tajawal/Tajawal-Regular.ttf',
          'assets/fonts/tajawal/Tajawal-Bold.ttf',
        ],
      ),
    ]) {
      final loader = FontLoader(family);
      for (final path in paths) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  tearDownAll(() async {
    await sl.reset();
  });

  const screens = [
    ('home', '/home'),
    ('pos', '/pos'),
    ('products', '/inventory'),
    ('sales', '/pos/sales'),
    ('customers', '/debt-ledger'),
    ('purchases', '/purchases'),
    ('stock-movements', '/inventory/stock-movements'),
    ('reports', '/reports'),
    ('tax-report', '/reports/tax-report'),
    ('settings', '/more'),
  ];

  testWidgets('desktop 1280 screens', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundary = GlobalKey();
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: const Locale('ar'),
        fallbackLocale: const Locale('ar'),
        path: 'assets/translations',
        child: RepaintBoundary(key: boundary, child: const BaseetApp()),
      ),
    );
    await settle(tester);

    final capture = Platform.environment['BASEET_CAPTURE_DIR'];

    Future<void> shoot(String name) async {
      if (capture == null) return;
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        await Directory(capture).create(recursive: true);
        await File('$capture/$name-1280.png').writeAsBytes(bytes);
        image.dispose();
      });
    }

    for (final (name, path) in screens) {
      // بنعدي على الرئيسية الأول: الراوتر واحد، فلو المسار المطلوب هو نفسه
      // اللي إحنا عليه مش بيحصل تنقّل.
      await tester.runAsync(() async {
        sl<AppRouter>().router.go('/home');
        await Future<void>.delayed(const Duration(milliseconds: 150));
        sl<AppRouter>().router.go(path);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await settle(tester);
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await settle(tester);
      }
      final err = tester.takeException();
      if (err != null) debugPrint('EXCEPTION on $name: $err');
      await shoot(name);
    }

    // الحوارات بتتصور بعد كل الشاشات، عشان أي حوار سايبه ما يفسدش صورة شاشة.
    for (final (path, label, title, shot) in [
      ('/inventory', 'إضافة منتج', 'إضافة منتج', 'product-dialog'),
      ('/debt-ledger', 'إضافة عميل جديد', 'إضافة عميل', 'customer-dialog'),
      ('/purchases', 'فاتورة شراء', 'فاتورة شراء', 'purchase-dialog'),
    ]) {
      // نقفل أي حوار سايب من اللي قبله.
      if (find.byIcon(Icons.close).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.close).first, warnIfMissed: false);
        await settle(tester);
      }
      await tester.runAsync(() async {
        sl<AppRouter>().router.go('/home');
        await Future<void>.delayed(const Duration(milliseconds: 150));
        sl<AppRouter>().router.go(path);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await settle(tester);
      await tester.tap(find.text(label).first, warnIfMissed: false);
      await settle(tester);
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await settle(tester);
      }
      final err = tester.takeException();
      if (err != null) debugPrint('EXCEPTION on $shot: $err');
      debugPrint(
        '$shot: expected «$title» '
        '${find.text(title).evaluate().isNotEmpty ? "found" : "MISSING"}',
      );
      await shoot(shot);
      if (find.byIcon(Icons.close).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.close).first, warnIfMissed: false);
        await settle(tester);
      }
      if (find.byIcon(Icons.close).evaluate().isNotEmpty) {
        debugPrint('DIALOG STILL OPEN after $shot');
      }
    }
    await tester.pump(const Duration(seconds: 2));
  });
}
