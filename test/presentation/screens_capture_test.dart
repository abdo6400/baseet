import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_bloc.dart';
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
    final font = FontLoader('IBM Plex Sans Arabic')
      ..addFont(rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf'));
    await font.load();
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
        if (name == 'debts') {
          final bloc = sl<CustomersListBloc>();
          // ignore: avoid_print
          print('DEBTS status=${bloc.state.status} '
              'count=${bloc.state.customers.length} '
              'err=${bloc.state.errorMessage}');
        }
        if (name == 'pos') {
          final bloc = sl<PosCatalogBloc>();
          // ignore: avoid_print
          print('POS state=${bloc.state.runtimeType}');
        }
        if (capture == null) continue;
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
    });
  }
}
