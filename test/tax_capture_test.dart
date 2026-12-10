import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/services/tax_settings.dart';
import 'package:baseet/features/business/presentation/widgets/tax_settings_section.dart';
import 'package:baseet/features/inventory/domain/usecases/get_inventory_usecase.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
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

/// الضريبة من الشاشة نفسها: تفعيل من الإعدادات، فاتورة، مرتجع، وتقريرها.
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

  testWidgets('VAT on, invoice with tax, and the tax report', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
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

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go(AppRoutes.more);
    await pumpUntilFound(tester, find.text('الضريبة'));
    await settle(tester, rounds: 8);

    // 1) تفعيل الضريبة من الإعدادات: المفتاح + النسبة + حفظ.
    final section = find.byType(TaxSettingsSection);
    await tapAndWait(
      tester,
      find.descendant(of: section, matching: find.byType(Switch)),
    );
    await settle(tester, rounds: 4);
    await tester.enterText(
      find.descendant(of: section, matching: find.byType(TextField)),
      '14',
    );
    await tester.pump();
    await tester.tap(
      find.descendant(of: section, matching: find.byType(FilledButton)),
    );
    await settle(tester, rounds: 10);

    // الحفظ بيتم في قاعدة البيانات على isolate حقيقي، فالوقت الوهمي في
    // التست مش مستني حد. بنقرا القيمة لحد ما تتكتب فعلًا بدل ما نفترض
    // إن عدد لفات معين كفاية (ده اللي كان بيخلي التست يفشل أحيانًا في CI).
    TaxSettings? saved;
    for (var tries = 0; tries < 25; tries++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await settle(tester, rounds: 2);
      saved = await tester.runAsync(() => sl<TaxSettingsStore>().read());
      if (saved != null && saved.enabled && saved.ratePercent == 14) break;
    }
    // ignore: avoid_print
    print('SETTINGS: enabled=${saved?.enabled} rate=${saved?.ratePercent}');
    expect(saved?.enabled, isTrue);
    expect(saved?.ratePercent, 14);

    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await settle(tester, rounds: 6);
    await capture(tester, boundary, 'tax-settings-1280');

    // 2) فاتورة ومرتجع حقيقيين بعد ما الضريبة اشتغلت.
    late double subtotal;
    late double tax;
    await tester.runAsync(() async {
      final db = await sl<AppDatabase>().database;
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
      final order = sale.getOrElse(() => throw StateError('sale failed'));
      subtotal = order.totalAmount - order.taxAmount;
      tax = order.taxAmount;
      await ReturnsLocalDataSource(
        sl<AppDatabase>(),
        const SystemOperationContext(),
      ).createReturn(orderId: order.id, quantitiesByProduct: {product.id: 1});
      final rows = await db.query('sales_returns');
      // ignore: avoid_print
      print(
        'INVOICE: subtotal=$subtotal tax=$tax total=${order.totalAmount} '
        '| returns=${rows.length}',
      );
    });
    expect(tax, greaterThan(0));

    // 3) تقرير الضريبة.
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push(AppRoutes.taxReport);
    await pumpUntilFound(tester, find.text('صافي الضريبة'));
    await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
    await settle(tester, rounds: 12);
    await capture(tester, boundary, 'tax-report-1280');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 2));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
  });
}
