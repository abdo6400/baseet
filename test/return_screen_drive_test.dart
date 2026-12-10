import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';
import 'package:baseet/features/returns/presentation/cubits/returns_cubit.dart';
import 'package:baseet/features/returns/presentation/pages/return_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// مرتجع حقيقي من شاشة المرتجع نفسها: نختار حبة، ندوس «ترجيع المحدد»،
/// ونتأكد من قاعدة البيانات إن المخزون رجع وحالة الفاتورة اتغيرت.
Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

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

  testWidgets('return screen puts stock back for a real invoice', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // فاتورة حقيقية من قاعدة البيانات + المخزون قبل المرتجع
    late String orderId;
    late String invoiceNumber;
    late InvoiceDocument document;
    late int stockBefore;
    late String productId;
    late dynamic db;

    await tester.runAsync(() async {
      db = await sl<AppDatabase>().database;
      final order = (await db.query(
        'orders',
        orderBy: 'createdAt DESC',
        limit: 1,
      )).single;
      orderId = order['id'] as String;
      invoiceNumber = order['invoiceNumber'] as String;
      final items = await db.query(
        'order_items',
        where: 'orderId = ?',
        whereArgs: [orderId],
      );
      productId = items.first['productId'] as String;
      stockBefore =
          (await db.query(
                'products',
                where: 'id = ?',
                whereArgs: [productId],
              )).single['stockQuantity']
              as int;
      document = InvoiceDocument(
        storeName: 'بقالة البركة والخير',
        storePhone: '01012345678',
        storeAddress: 'شارع الهرم، الجيزة',
        invoiceNumber: invoiceNumber,
        createdAt: DateTime.parse(order['createdAt'] as String),
        customerName: (order['customerName'] as String?) ?? 'بيع بدون اسم عميل',
        paymentLabel: 'نقدي',
        lines: [
          for (final item in items)
            InvoiceLine(
              productId: item['productId'] as String,
              name: item['productName'] as String,
              quantity: item['quantity'] as int,
              price: (item['customPrice'] as num).toDouble(),
              total:
                  (item['customPrice'] as num).toDouble() *
                  (item['quantity'] as int),
            ),
        ],
        total: (order['totalAmount'] as num).toDouble(),
        paid: (order['paidAmount'] as num).toDouble(),
        remaining: (order['remainingAmount'] as num).toDouble(),
      );
    });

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

    ConstantsManager.rootNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<ReturnsCubit>(
          create: (_) => sl<ReturnsCubit>(),
          child: ReturnPage(document: document, orderId: orderId),
        ),
      ),
    );
    await settle(tester);
    await capture(tester, boundary, 'return-screen-1280');

    // نرجّع حبة واحدة من أول صنف
    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await settle(tester, rounds: 6);
    await capture(tester, boundary, 'return-screen-picked-1280');

    await tester.tap(find.text('ترجيع المحدد'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)),
    );
    await settle(tester, rounds: 20);

    late List<Map<String, Object?>> returns;
    late int stockAfter;
    late Map<String, Object?> orderAfter;
    await tester.runAsync(() async {
      returns = await db.query('sales_returns');
      stockAfter =
          (await db.query(
                'products',
                where: 'id = ?',
                whereArgs: [productId],
              )).single['stockQuantity']
              as int;
      orderAfter = (await db.query(
        'orders',
        where: 'id = ?',
        whereArgs: [orderId],
      )).single;
    });

    // ignore: avoid_print
    print(
      'RETURN DRIVE: $invoiceNumber docs=${returns.length} '
      'stock $stockBefore -> $stockAfter status=${orderAfter['status']}',
    );

    expect(returns, hasLength(1), reason: 'المرتجع ما اتسجلش');
    expect(stockAfter, stockBefore + 1, reason: 'المخزون مارجعش');
    expect(orderAfter['status'], isNot('completed'));
  });
}
