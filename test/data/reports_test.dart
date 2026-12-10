import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/shifts/data/datasources/shift_local_datasource.dart';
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

/// تقرير اليوم لازم يطابق الفواتير والمرتجعات اللي حصلت فعلًا.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late SequencedContext context;
  late ProcessCheckoutUseCase checkout;
  late ReturnsLocalDataSource returns;
  late ReportsLocalDataSourceImpl reports;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    await openTestShift(db);
    database = AppDatabase.forTesting(db);
    context = SequencedContext();
    checkout = ProcessCheckoutUseCase(
      PosRepositoryImpl(
        PosLocalDataSourceImpl(
          database: database,
          context: context,
          audit: AuditRecorder(context, MutableActorContext()),
        ),
      ),
      context,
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

  test('report nets returns out of sales, cash and profit', () async {
    final sale = await checkout(
      saleParams(
        items: [CartItemEntity(product: product, quantity: 3)],
        paymentMethod: PaymentMethod.cash,
      ),
    );
    expect(sale.isRight(), isTrue);
    final order = (await db.query('orders')).single;

    await returns.createReturn(
      orderId: order['id'] as String,
      quantitiesByProduct: const {'p1': 1},
    );

    final summary = await reports.getReportSummary(ReportPeriod.today);

    // ignore: avoid_print
    print(
      'REPORT: sales=${summary.totalSales.toStringAsFixed(2)} '
      'returns=${summary.returnsTotal.toStringAsFixed(2)} '
      'cash=${summary.cashSales.toStringAsFixed(2)} '
      'debt=${summary.debtSales.toStringAsFixed(2)} '
      'profit=${summary.netProfit.toStringAsFixed(2)} '
      'invoices=${summary.totalInvoicesCount}',
    );

    // 3 حبات بـ10 = 30، رجع منها 1 = 10، فالباقي 20 كاش.
    expect(summary.totalSales, 30);
    expect(summary.returnsTotal, 10);
    expect(summary.cashSales, 20);
    expect(summary.debtSales, 0);
    // الربح: (10-3) * 2 حبة = 14.
    expect(summary.netProfit, 14);
    expect(summary.totalInvoicesCount, 1);
    expect(summary.topProducts.single.soldQuantity, 3);

    // الفاتورة الملغية متتحسبش خالص.
    await db.update('orders', {'status': 'void'});
    final afterVoid = await reports.getReportSummary(ReportPeriod.today);
    expect(afterVoid.totalSales, 0);
    expect(afterVoid.netProfit, 0);
  });
}
