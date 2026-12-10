import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// شاشة التفعيل على الموبايل (٣٦٠): الكتلة تاخد الشاشة من غير قص.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final tempDir = Directory.systemTemp.createTempSync('baseet_phone').path;
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => tempDir);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await initLocator();
    final loader = FontLoader('IBM Plex Sans Arabic');
    for (final path in const [
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
    ]) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  tearDownAll(() async => sl.reset());

  testWidgets('activation on a 360 phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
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
        await File('$capture/$name-360.png').writeAsBytes(bytes);
        image.dispose();
      });
    }

    // نفس ترتيب شاشة ١٢٨٠ اللي بيشتغل: قراءة حالة الترخيص، وبعدين
    // التنقل، فقاعدة البيانات بتبقى فتحت قبل شاشة التفعيل.
    Future<void> go(String path) async {
      await tester.runAsync(() async {
        sl<AppRouter>().router.go(path);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await settle(tester);
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await settle(tester);
      }
    }

    await tester.runAsync(() => sl<LicenseCubit>().refresh());
    await settle(tester);
    await go('/home');
    await go('/activation');
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await settle(tester);
    }
    expect(find.text('الصق الكود هنا'), findsOneWidget);
    // كود الجهاز لازم يبان، مش شرطة.
    await shoot('activation');
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            RegExp(r'^[0-9A-Z]{8}$').hasMatch(widget.data ?? ''),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'ZZZZ-0000-1111');
    await tester.pump();
    await tester.tap(find.text('فعّل البرنامج'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await settle(tester);
    expect(find.textContaining('الكود مش كامل'), findsOneWidget);
    await shoot('activation-error');

    // قاعدة البيانات في التست بتتقفل مع الـ locator في tearDownAll.
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final db = await sl<AppDatabase>().database;
      await db.close();
    });
  });
}
