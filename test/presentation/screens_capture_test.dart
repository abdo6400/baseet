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
import 'package:baseet/features/business/presentation/widgets/theme_picker.dart';
import 'package:baseet/core/theme/palettes/app_palette.dart';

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
        ]
      ),
      (
        'Almarai',
        [
          'assets/fonts/almarai/Almarai-Regular.ttf',
          'assets/fonts/almarai/Almarai-Bold.ttf',
        ]
      ),
      (
        'Tajawal',
        [
          'assets/fonts/tajawal/Tajawal-Regular.ttf',
          'assets/fonts/tajawal/Tajawal-Bold.ttf',
        ]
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
    ('inventory', '/inventory'),
    ('invoices', '/sales'),
    ('debts', '/debt-ledger'),
    ('reports', '/reports'),
    ('settings', '/more'),
  ];

  for (final (width, height) in [(360.0, 800.0), (1280.0, 800.0)]) {
    testWidgets('capture screens at ${width.toInt()}px', (tester) async {
      tester.view.physicalSize = Size(width, height);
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
      final tag = width.toInt();

      // بنصوّر نفس الـ RepaintBoundary اللي حوالين التطبيق.
      Future<void> shoot(String name) async {
        if (capture == null) return;
        await tester.runAsync(() async {
          final image = await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
          final bytes =
              (await image.toByteData(format: ui.ImageByteFormat.png))!
                  .buffer
                  .asUint8List();
          await Directory(capture).create(recursive: true);
          await File('$capture/$name-$tag.png').writeAsBytes(bytes);
          image.dispose();
        });
      }

      for (final (name, path) in screens) {
        // التنقل وقراءة الداتا من قاعدة البيانات شغل حقيقي، فبنسيبه يخلص
        // بره زمن الاختبار الوهمي وبعدها بنرسم.
        await tester.runAsync(() async {
          sl<AppRouter>().router.go(path);
          await Future<void>.delayed(const Duration(milliseconds: 900));
        });
        await settle(tester);
        // بعض الشاشات بتحمّل من قاعدة البيانات بعد أول رسم، فبنكرر
        // (وقت حقيقي + رسم) لحد ما الداتا تستقر.
        for (var i = 0; i < 4; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 500)),
          );
          await settle(tester);
        }
        expect(tester.takeException(), isNull, reason: 'screen $name');
        await shoot(name);

        // لقطات متتابعة لحركة إضافة صنف للسلة على مقاس ويندوز،
        // بتتجمع بعدين في GIF قصير.
        if (name == 'pos' && width > 700 && capture != null) {
          final card = find.text('زيت عافية ذرة 800 مل').first;
          await tester.tap(card, warnIfMissed: false);
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 70));
            await shoot('pos-anim-$i');
          }
          await settle(tester);
        }
      }
    });
  }

  for (final (w, h, label) in [
    (360.0, 800.0, '360'),
    (1280.0, 800.0, '1280')
  ]) {
    testWidgets('theme switch at ${label}px', (tester) async {
      tester.view.physicalSize = Size(w, h);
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
          final image = await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
          final bytes =
              (await image.toByteData(format: ui.ImageByteFormat.png))!
                  .buffer
                  .asUint8List();
          await Directory(capture).create(recursive: true);
          await File('$capture/$name-$label.png').writeAsBytes(bytes);
          image.dispose();
        });
      }

      Future<void> go(String path) async {
        await tester.runAsync(() async {
          sl<AppRouter>().router.go(path);
          await Future<void>.delayed(const Duration(milliseconds: 900));
        });
        await settle(tester);
        for (var i = 0; i < 3; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 500)),
          );
          await settle(tester);
        }
      }

      // الشاشة زي ما هي بالأخضر الحالي
      await go('/more');
      await shoot('theme-settings-emerald');
      await go('/home');
      await shoot('theme-home-emerald');
      await go('/pos');
      await shoot('theme-pos-emerald');

      // نغيّر اللوحة من الإعدادات زي المستخدم بالظبط
      await go('/more');
      // أسماء اللوحات اتغيرت مع التصميم الجديد، فبندوس على تاني لوحة في القايمة.
      final palettes = find.descendant(
        of: find.byType(ThemePicker),
        matching: find.byType(InkWell),
      );
      final navyIndex = AppPalettes.all.indexWhere((p) => p.id == 'navy');
      // كارت اللوحة ممكن يكون تحت الشاشة (الإعدادات طويلة)، فبنزوّم عليه
      // الأول وبعدين بندوس، وإلا الدوسة بتروح في الفراغ.
      await tester.ensureVisible(palettes.at(navyIndex));
      await settle(tester);
      await tester.tap(palettes.at(navyIndex), warnIfMissed: false);
      await settle(tester);
      await shoot('theme-settings-navy');
      await go('/home');
      await shoot('theme-home-navy');
      await go('/pos');
      await shoot('theme-pos-navy');

      // والتغيير اتحفظ في الإعدادات؟
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_palette'), 'navy');
    });
  }
}
