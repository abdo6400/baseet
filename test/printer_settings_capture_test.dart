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

/// بيفتح التطبيق الحقيقي، يروح الإعدادات، ويدوس «اختبار الاتصال» والطابعة
/// عبارة عن سيرفر TCP محلي شغال فعلًا — عشان اللقطة تبان بنتيجة حقيقية.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final tempDir = Directory.systemTemp.createTempSync('baseet_test').path;
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => tempDir);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await initLocator();
    for (final (family, paths) in [
      (
        'IBM Plex Sans Arabic',
        [
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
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

  tearDownAll(() async => sl.reset());

  testWidgets('printer settings at 1280px', (tester) async {
    // «طابعة» حقيقية: سيرفر TCP محلي بيستقبل البايتات.
    // لازم جوه runAsync لأن الـ widget tests بيوقفوا الـ IO الحقيقي.
    late ServerSocket server;
    final received = <int>[];
    await tester.runAsync(() async {
      server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((socket) {
        socket.listen(received.addAll, onDone: socket.destroy);
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('printer_host', '127.0.0.1');
      await prefs.setInt('printer_port', server.port);
    });

    tester.view.physicalSize = const Size(1280, 1700);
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

    await tester.runAsync(() async {
      sl<AppRouter>().router.go('/more');
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await settle(tester);

    // ننده الدالة الحقيقية لزرار «اختبار الاتصال» جوه runAsync، لأن سوكت
    // حقيقي مش بيشتغل جوه الساعة الوهمية بتاعة الاختبارات.
    final testButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'اختبار الاتصال'),
    );
    await tester.runAsync(() async {
      testButton.onPressed!();
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await settle(tester);

    // رقم حقيقي للتقارير: كام بايت وصلوا للسيرفر اللي بيلعب دور الطابعة.
    // ignore: avoid_print
    print('printer received ${received.length} bytes');
    expect(received, isNotEmpty, reason: 'الطابعة ما استلمتش أي بايت');

    final capture = Platform.environment['BASEET_CAPTURE_DIR'];
    if (capture != null) {
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        await Directory(capture).create(recursive: true);
        await File('$capture/printer-settings-1280.png').writeAsBytes(bytes);
        image.dispose();
      });
    }
    await tester.runAsync(() => server.close());
  });
}
