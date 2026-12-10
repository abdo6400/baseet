import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/inventory/domain/usecases/get_inventory_usecase.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/purchases/data/datasources/purchases_local_datasource.dart';
import 'package:baseet/features/purchases/domain/entities/purchase.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/drive_harness.dart';
import 'support/test_sale.dart';

/// بيع وشراء حقيقيين، وبعدين شاشة السجل نفسها بتتعرض عليهم.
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

  testWidgets('stock log shows the sale and the purchase with balances', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late dynamic db;
    await tester.runAsync(() async {
      db = await sl<AppDatabase>().database;
    });

    // 1) بيع حبتين من أول صنف عنده مخزون يكفي.
    late String productId;
    late String productName;
    late int before;
    late int afterSale;
    await tester.runAsync(() async {
      final catalog = await sl<GetInventoryUseCase>()(
        const GetInventoryParams(),
      );
      final products = catalog.getOrElse(() => []);
      final enough = products.where((p) => p.stockQuantity >= 6).toList();
      final product = enough.isNotEmpty ? enough.first : products.first;
      productId = product.id;
      productName = product.name;
      before = product.stockQuantity;
      await openTestShift(await sl<AppDatabase>().database);
      final sale = await sl<ProcessCheckoutUseCase>()(
        saleParams(
          items: [CartItemEntity(product: product, quantity: 2)],
          paymentMethod: PaymentMethod.cash,
        ),
      );
      // ignore: avoid_print
      print('SALE: ${sale.fold((f) => f.message, (o) => o.invoiceNumber)}');
      final row = (await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      ))
          .single;
      afterSale = row['stockQuantity'] as int;
    });

    // 2) شراء 3 حبات من نفس الصنف من مورد.
    late int afterPurchase;
    await tester.runAsync(() async {
      final purchases = PurchasesLocalDataSource(
        sl<AppDatabase>(),
        const SystemOperationContext(),
      );
      final supplier = await purchases.createSupplier(name: 'مورد الألبان');
      await purchases.createPurchase(
        supplierId: supplier.id,
        lines: [
          PurchaseDraftLine(productId: productId, quantity: 3, unitCost: 7),
        ],
        paidAmount: 21,
        paymentMethod: 'cash',
      );
      final row = (await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      ))
          .single;
      afterPurchase = row['stockQuantity'] as int;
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

    // مربع السجل على الرئيسية لازم يظهر بالعربي مش بالمفتاح.
    expect('simple.movements'.lang, 'حركة المخزون');
    await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
    await settle(tester, rounds: 12);
    await capture(tester, boundary, 'home-movements-tile-1280');

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).push(AppRoutes.stockMovements);
    await pumpUntilFound(tester, find.text('حركة المخزون'));
    await pumpUntilFound(tester, find.text(productName));
    await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
    await settle(tester, rounds: 12);
    await capture(tester, boundary, 'stock-movements-1280');

    // نفس الشاشة على الموبايل.
    tester.view.physicalSize = const Size(360, 800);
    await settle(tester, rounds: 10);
    await capture(tester, boundary, 'stock-movements-360');

    // ignore: avoid_print
    print(
      'STOCK DRIVE: $productName $before -> $afterSale (sale 2) -> '
      '$afterPurchase (purchase 3)',
    );

    expect(afterSale, before - 2);
    expect(afterPurchase, afterSale + 3);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 2));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
  });
}
