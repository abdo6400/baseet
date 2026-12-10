import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/inventory/domain/usecases/get_inventory_usecase.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/reports/data/datasources/reports_local_datasource.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';
import 'package:baseet/features/returns/data/datasources/returns_local_datasource.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/drive_harness.dart';
import 'support/test_sale.dart';

/// تقرير اليوم بعد بيع ومرتجع حقيقيين: الأرقام على الشاشة هي أرقام البيانات.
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

  testWidgets('report tiles show sales after returns and the real profit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late dynamic db;
    late double returnsTotal;
    late double profit;
    late double sales;
    await tester.runAsync(() async {
      db = await sl<AppDatabase>().database;
      final catalog = await sl<GetInventoryUseCase>()(
        const GetInventoryParams(),
      );
      final products = catalog.getOrElse(() => []);
      final enough = products.where((p) => p.stockQuantity >= 4).toList();
      final product = enough.isNotEmpty ? enough.first : products.first;

      await openTestShift(await sl<AppDatabase>().database);

      final sale = await sl<ProcessCheckoutUseCase>()(
        saleParams(
          items: [CartItemEntity(product: product, quantity: 3)],
          paymentMethod: PaymentMethod.cash,
        ),
      );
      final invoice = sale.fold((f) => f.message, (o) => o.invoiceNumber);
      final order = (await db.query(
        'orders',
        where: 'invoiceNumber = ?',
        whereArgs: [invoice],
      ))
          .single;

      final returns = ReturnsLocalDataSource(
        sl<AppDatabase>(),
        const SystemOperationContext(),
      );
      await returns.createReturn(
        orderId: order['id'] as String,
        quantitiesByProduct: {product.id: 1},
      );

      final summary = await sl<ReportsLocalDataSource>().getReportSummary(
        ReportPeriod.today,
      );
      sales = summary.totalSales;
      returnsTotal = summary.returnsTotal;
      profit = summary.netProfit;
      // ignore: avoid_print
      print(
        'REPORT DRIVE: invoice=$invoice sales=${sales.toStringAsFixed(2)} '
        'returns=${returnsTotal.toStringAsFixed(2)} '
        'profit=${profit.toStringAsFixed(2)}',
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

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go(AppRoutes.reports);
    await pumpUntilFound(tester, find.text('المرتجعات'));
    await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
    await settle(tester, rounds: 12);
    await capture(tester, boundary, 'reports-after-return-1280');

    // اللي على الشاشة هو نفس أرقام التقرير من البيانات.
    // الشاشة بتعرض الفلوس بالصيغة العربية-هندية، فالمقارنة بنفس الصيغة.
    expect(find.textContaining(returnsTotal.money), findsWidgets);
    expect(find.textContaining(profit.money), findsWidgets);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 2));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
  });
}
