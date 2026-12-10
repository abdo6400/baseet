import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/shifts/data/datasources/shift_local_datasource.dart';
import 'package:baseet/core/services/tax_settings.dart';
import 'package:baseet/features/pos/data/datasources/pos_local_datasource.dart';
import 'package:baseet/features/pos/data/repositories/pos_repository_impl.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/reports/data/datasources/reports_local_datasource.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';
import 'package:baseet/features/returns/data/datasources/returns_local_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../domain/checkout_test.dart' show product;
import '../support/test_sale.dart';

/// نفس الوقت الثابت، بس كل مستند بياخد id جديد.
class SequencedContext implements OperationContext {
  int _counter = 0;
  @override
  DateTime now() => DateTime(2026, 10, 17, 12);
  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// الضريبة: بتتحسب على الفاتورة، بترجع مع المرتجع، وبتظهر في تقريرها.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late SequencedContext context;
  late TaxSettingsStore taxStore;
  late ProcessCheckoutUseCase checkout;
  late ReturnsLocalDataSource returns;
  late ReportsLocalDataSourceImpl reports;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    await openTestShift(db);
    database = AppDatabase.forTesting(db);
    context = SequencedContext();
    taxStore = TaxSettingsStore(database);
    checkout = ProcessCheckoutUseCase(
      PosRepositoryImpl(
        PosLocalDataSourceImpl(
          database: database,
          context: context,
          audit: AuditRecorder(context, MutableActorContext()),
        ),
      ),
      context,
      taxSettings: taxStore,
    );
    returns = ReturnsLocalDataSource(database, context);
    reports = ReportsLocalDataSourceImpl(
      database: database,
      context: context,
      shifts: ShiftLocalDataSource(
        database,
        context,
        AuditRecorder(context, MutableActorContext()),
      ),
    );

    await db.insert('categories', {
      'id': 'c1',
      'name': 'Food',
      'iconName': 'grid',
    });
    await db.insert('products', {
      'id': 'p1',
      'name': 'Milk',
      'barcode': '123',
      'categoryId': 'c1',
      'categoryName': 'Food',
      'buyPrice': 3,
      'sellPrice': 10,
      'stockQuantity': 10,
    });
    await db.insert('customers', {
      'id': 'customer',
      'name': 'Customer',
      'phone': '123',
      'totalDebt': 0,
      'creditLimit': 100,
      'status': 'regular',
    });
  });

  tearDown(() => db.close());

  test('VAT is added to the invoice, refunded on return, and reported',
      () async {
    await taxStore.save(const TaxSettings(enabled: true, ratePercent: 14));

    final settings = await taxStore.read();
    // ignore: avoid_print
    print(
      'SETTINGS enabled=${settings.enabled} rate=${settings.ratePercent} active=${settings.active}',
    );
    final rows = await db.query('store_settings');
    // ignore: avoid_print
    print('ROWS $rows');
    final sale = await checkout(
      saleParams(
        items: [CartItemEntity(product: product, quantity: 3)],
        paymentMethod: PaymentMethod.cash,
      ),
    );
    final order = sale.getOrElse(() => throw StateError('sale failed'));
    final saved = (await db.query('orders')).single;

    // ignore: avoid_print
    print(
      'ORDER tax=${order.taxAmount} rate=${order.taxRate} total=${order.totalAmount} rowTax=${saved['taxAmount']}',
    );
    // 3 حبات × 10 = 30، ضريبة 14% = 4.20، الإجمالي 34.20.
    expect(order.taxAmount, 4.2);
    expect(order.taxRate, 14);
    expect(order.totalAmount, 34.2);
    expect(saved['taxAmount'], 4.2);

    // مرتجع حبة واحدة: 10 + ضريبة 1.40 = 11.40.
    await returns.createReturn(
      orderId: order.id,
      quantitiesByProduct: const {'p1': 1},
    );
    final returnRow = (await db.query('sales_returns')).single;
    expect((returnRow['taxAmount'] as num).toDouble(), 1.4);
    expect((returnRow['totalAmount'] as num).toDouble(), 11.4);

    final tax = await reports.getTaxSummary(ReportPeriod.today);
    // ignore: avoid_print
    print(
      'TAX: sales=${tax.taxableSales.toStringAsFixed(2)} '
      'collected=${tax.taxCollected.toStringAsFixed(2)} '
      'returns=${tax.returnsTaxable.toStringAsFixed(2)} '
      'returnsTax=${tax.taxOnReturns.toStringAsFixed(2)} '
      'net=${tax.netTax.toStringAsFixed(2)} '
      'invoices=${tax.invoicesCount} returns=${tax.returnsCount}',
    );

    expect(tax.taxableSales, 30);
    expect(tax.taxCollected, 4.2);
    expect(tax.returnsTaxable, 10);
    expect(tax.taxOnReturns, 1.4);
    expect(tax.netTax, 2.8);
    expect(tax.invoicesCount, 1);
    expect(tax.returnsCount, 1);

    // التقرير العام بيستخدم نفس الأرقام: المبيعات 34.20 والمرتجعات 11.40.
    final summary = await reports.getReportSummary(ReportPeriod.today);
    expect(summary.totalSales, 34.2);
    expect(summary.returnsTotal, 11.4);

    // لو الضريبة اتقفلت، الفواتير الجديدة بتطلع بدونها.
    await taxStore.save(const TaxSettings());
    final plain = await checkout(
      saleParams(
        items: [CartItemEntity(product: product, quantity: 1)],
        paymentMethod: PaymentMethod.cash,
      ),
    );
    final plainOrder = plain.getOrElse(() => throw StateError('sale failed'));
    expect(plainOrder.taxAmount, 0);
    expect(plainOrder.totalAmount, 10);
  });
}
