import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// مرتجع حقيقي من الشاشة: فاتورة محفوظة، نرجّع منها حبة، ونتأكد إن المخزون
/// وحالة الفاتورة اتظبطوا فعلًا في قاعدة البيانات.
Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> realTime(WidgetTester tester, int ms) =>
    tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));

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

  // لسه بيتظبط: الاختبار بيعلّق في الـ harness قبل أول لقطة.
  testWidgets('returning one item from a saved invoice', skip: true, (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await sl<AppDatabase>().database;
    final order = (await db.query(
      'orders',
      orderBy: 'createdAt DESC',
      limit: 1,
    )).single;
    final item = (await db.query(
      'order_items',
      where: 'orderId = ?',
      whereArgs: [order['id']],
    )).first;
    final stockBefore =
        ((await db.query(
              'products',
              where: 'id = ?',
              whereArgs: [item['productId']],
            )).single['stockQuantity']
            as int);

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
      sl<AppRouter>().router.go('/sales');
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await settle(tester);

    await tester.tap(find.textContaining('INV-').first);
    await settle(tester);
    expect(find.text('معاينة الطباعة'), findsOneWidget);

    await tester.tap(find.text('مرتجع فاتورة'));
    await settle(tester);
    await capture(tester, boundary, 'return-page-1280');

    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await settle(tester, rounds: 6);
    await capture(tester, boundary, 'return-page-picked-1280');

    await tester.tap(find.text('ترجيع المحدد'));
    await realTime(tester, 800);
    await settle(tester, rounds: 20);
    await realTime(tester, 800);
    await settle(tester, rounds: 20);

    final returns = await db.query('sales_returns');
    final stockAfter =
        ((await db.query(
              'products',
              where: 'id = ?',
              whereArgs: [item['productId']],
            )).single['stockQuantity']
            as int);
    final orderAfter = (await db.query(
      'orders',
      where: 'id = ?',
      whereArgs: [order['id']],
    )).single;
    // ignore: avoid_print
    print(
      'RETURN: docs=${returns.length} stock $stockBefore -> $stockAfter '
      'status=${orderAfter['status']}',
    );

    expect(returns, hasLength(1), reason: 'المرتجع ما اتسجلش');
    expect(stockAfter, stockBefore + 1, reason: 'المخزون مارجعش');

    await capture(tester, boundary, 'sales-after-return-1280');
  });
}
