import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/debt_ledger/domain/usecases/add_payment_voucher_usecase.dart';
import 'package:baseet/features/inventory/domain/usecases/get_inventory_usecase.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/purchases/data/datasources/purchases_local_datasource.dart';
import 'package:baseet/features/purchases/domain/entities/purchase.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/drive_harness.dart';
import 'support/test_sale.dart';

/// كشف حساب المورد وكشف حساب العميل، بعد حركات حقيقية.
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

  testWidgets('supplier and customer statements', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late String supplierId;
    late String customerId;
    late String customerName;
    late double supplierDebt;
    await tester.runAsync(() async {
      final db = await sl<AppDatabase>().database;
      final catalog = await sl<GetInventoryUseCase>()(
        const GetInventoryParams(),
      );
      final products = catalog.getOrElse(() => []);
      final enough = products.where((p) => p.stockQuantity >= 5).toList();
      final product = enough.isNotEmpty ? enough.first : products.first;

      // 1) المورد: فاتورة آجلة 2×10 ودفعة 5.
      final purchases = PurchasesLocalDataSource(
        sl<AppDatabase>(),
        const SystemOperationContext(),
      );
      final supplier = await purchases.createSupplier(
        name: 'شركة الألبان',
        phone: '0223456789',
      );
      supplierId = supplier.id;
      await purchases.createPurchase(
        supplierId: supplier.id,
        lines: [
          PurchaseDraftLine(productId: product.id, quantity: 2, unitCost: 10),
        ],
        paidAmount: 0,
        paymentMethod: 'credit',
      );
      await purchases.paySupplier(supplierId: supplier.id, amount: 5);
      supplierDebt = (await purchases.suppliers()).first.totalDebt;

      // 2) العميل: بيع آجل حبتين، وبعدها دفعة.
      final customers = await db.query('customers', limit: 1);
      customerId = customers.single['id'] as String;
      customerName = customers.single['name'] as String;
      await openTestShift(await sl<AppDatabase>().database);
      final sale = await sl<ProcessCheckoutUseCase>()(
        saleParams(
          items: [CartItemEntity(product: product, quantity: 2)],
          paymentMethod: PaymentMethod.debt,
          customerId: customerId,
          customerName: customerName,
        ),
      );
      // ignore: avoid_print
      print('SALE: ${sale.fold((f) => f.message, (o) => o.invoiceNumber)}');
      final voucher = await sl<AddPaymentVoucherUseCase>()(
        AddPaymentVoucherParams(
          customerId: customerId,
          amount: 5,
          notes: 'دفعة تجريبية',
        ),
      );
      // ignore: avoid_print
      print('VOUCHER: ${voucher.fold((f) => f.message, (o) => 'ok')}');
      // ignore: avoid_print
      print('LEDGER DRIVE: supplier debt=$supplierDebt customer=$customerName');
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

    // كشف المورد
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push(AppRoutes.supplierStatementPath(supplierId));
    await pumpUntilFound(tester, find.text('كشف حساب المورد'));
    await pumpUntilFound(tester, find.text('شركة الألبان'));
    await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
    await settle(tester, rounds: 12);
    await capture(tester, boundary, 'supplier-statement-1280');

    // كشف العميل
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push(AppRoutes.customerStatementPath(customerId));
    await settle(tester, rounds: 14);
    await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
    await settle(tester, rounds: 10);
    await capture(tester, boundary, 'customer-statement-1280');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 2));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();

    // نستنى شغل قاعدة البيانات اللي شغال في الخلفية يخلص: لو التست قفل
    // والاستعلام لسه مستني القفل، بيفضل مؤقت مفتوح والتست بيفشل.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump();
  });
}
