import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/purchases/presentation/cubits/purchases_cubit.dart';
import 'package:baseet/features/purchases/presentation/pages/purchases_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

/// شراء حقيقي من الشاشات نفسها: مورد جديد، فاتورة، وبعدين نتأكد من المخزون
/// واللي علينا للمورد في قاعدة البيانات.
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

  testWidgets('supplier and purchase flow updates stock and supplier debt',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late dynamic db;
    late String productId;
    late int stockBefore;
    await tester.runAsync(() async {
      db = await sl<AppDatabase>().database;
      final product = (await db.query('products', limit: 1)).single;
      productId = product['id'] as String;
      stockBefore = product['stockQuantity'] as int;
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
        builder: (_) => BlocProvider<PurchasesCubit>(
          create: (_) => sl<PurchasesCubit>()..load(),
          child: const PurchasesPage(),
        ),
      ),
    );
    await settle(tester);
    await capture(tester, boundary, 'purchases-empty-1280');

    // مورد جديد من الديالوج
    await tester.tap(find.text('مورد جديد'));
    await settle(tester, rounds: 6);
    await tester.enterText(find.byType(TextField).first, 'شركة الألبان');
    await tester.enterText(find.byType(TextField).last, '0223456789');
    await settle(tester, rounds: 4);
    await tester.tap(find.text('حفظ'));
    // قاعدة البيانات بتشتغل في عزلة، فمحتاجة وقت حقيقي مش pump.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1800)));
    await settle(tester, rounds: 30);
    await capture(tester, boundary, 'purchases-supplier-added-1280');

    // فاتورة شراء جديدة
    await tester.tap(find.text('فاتورة شراء'));
    await settle(tester, rounds: 10);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1800)));
    await settle(tester, rounds: 20);
    await capture(tester, boundary, 'purchase-editor-1280');

    // اختيار المورد من القايمة
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await settle(tester, rounds: 10);
    await tester.tap(find.text('شركة الألبان').last);
    await settle(tester, rounds: 10);

    // إضافة صنفين: واحد مرتين وواحد مرة
    await tester.tap(find.byType(ListTile).first);
    await settle(tester, rounds: 4);
    await tester.tap(find.byType(ListTile).first);
    await settle(tester, rounds: 4);
    await tester.tap(find.byType(ListTile).at(1));
    await settle(tester, rounds: 6);
    await capture(tester, boundary, 'purchase-editor-lines-1280');

    await tester.tap(find.text('حفظ الفاتورة'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2000)));
    await settle(tester, rounds: 30);
    await capture(tester, boundary, 'purchases-after-1280');

    late List<Map<String, Object?>> purchases;
    late List<Map<String, Object?>> suppliers;
    late int stockAfter;
    await tester.runAsync(() async {
      purchases = await db.query('purchases');
      suppliers = await db.query('suppliers');
      stockAfter =
          (await db.query('products', where: 'id = ?', whereArgs: [productId]))
              .single['stockQuantity'] as int;
    });

    final total = purchases.isEmpty
        ? 0.0
        : (purchases.single['totalAmount'] as num).toDouble();
    // ignore: avoid_print
    print('PURCHASE DRIVE: docs=${purchases.length} '
        'total=${total.toStringAsFixed(2)} '
        'debt=${(suppliers.single['totalDebt'] as num).toStringAsFixed(2)} '
        'stock $stockBefore -> $stockAfter');

    expect(purchases, hasLength(1), reason: 'فاتورة الشراء ما اتسجلتش');
    expect(stockAfter, greaterThan(stockBefore), reason: 'المخزون مازادش');
    expect((suppliers.single['totalDebt'] as num).toDouble(), total);
  });
}
