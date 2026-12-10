import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/purchases/data/datasources/purchases_local_datasource.dart';
import 'package:baseet/features/purchases/domain/entities/purchase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// نفس الوقت الثابت، بس كل مستند بياخد id جديد.
class SequencedContext implements OperationContext {
  int _counter = 0;
  @override
  DateTime now() => DateTime(2026, 10, 17, 12, _counter);
  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// كشف المورد: الفواتير والدفعات والرصيد بعد كل حركة لازم يطابقوا اللي علينا.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late SequencedContext context;
  late PurchasesLocalDataSource purchases;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    context = SequencedContext();
    purchases = PurchasesLocalDataSource(database, context);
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
  });

  tearDown(() => db.close());

  test('supplier statement balances match the supplier debt', () async {
    final supplier = await purchases.createSupplier(name: 'مورد الألبان');
    // فاتورة آجلة 2×10 = 20
    await purchases.createPurchase(
      supplierId: supplier.id,
      lines: const [
        PurchaseDraftLine(productId: 'p1', quantity: 2, unitCost: 10),
      ],
      paidAmount: 0,
      paymentMethod: 'credit',
    );
    // فاتورة آجلة 3×10 = 30
    await purchases.createPurchase(
      supplierId: supplier.id,
      lines: const [
        PurchaseDraftLine(productId: 'p1', quantity: 3, unitCost: 10),
      ],
      paidAmount: 0,
      paymentMethod: 'credit',
    );
    // دفعة 15
    await purchases.paySupplier(supplierId: supplier.id, amount: 15);

    final statement = await purchases.supplierStatement(supplier.id);
    final lines = statement.entries
        .map(
          (e) =>
              '${e.isPayment ? 'pay' : 'buy'} '
              '${e.amount.toStringAsFixed(2)} -> ${e.balanceAfter.toStringAsFixed(2)}',
        )
        .toList();
    // ignore: avoid_print
    print(
      'SUPPLIER STATEMENT (newest first): ${lines.join(' | ')} | '
      'debt=${statement.totalDebt.toStringAsFixed(2)} '
      'bought=${statement.totalPurchases.toStringAsFixed(2)} '
      'paid=${statement.totalPayments.toStringAsFixed(2)}',
    );

    expect(statement.entries, hasLength(3));
    // الأحدث الأول: الدفعة، وبعدين الفاتورتين.
    expect(statement.entries[0].isPayment, isTrue);
    expect(statement.entries[0].balanceAfter, 35);
    expect(statement.entries[1].balanceAfter, 50);
    expect(statement.entries[2].balanceAfter, 20);
    expect(statement.totalPurchases, 50);
    expect(statement.totalPayments, 15);
    // آخر رصيد في الكشف = اللي علينا للمورد فعلاً.
    expect(statement.totalDebt, 35);
    expect(statement.entries.first.balanceAfter, statement.totalDebt);

    // فاتورة كاش: بتظهر كفاتورة + دفعة في نفس اللحظة، من غير ما تزوّد الدين.
    await purchases.createPurchase(
      supplierId: supplier.id,
      lines: const [
        PurchaseDraftLine(productId: 'p1', quantity: 1, unitCost: 10),
      ],
      paidAmount: 10,
      paymentMethod: 'cash',
    );
    final after = await purchases.supplierStatement(supplier.id);
    expect(after.totalDebt, 35, reason: 'الكاش مابيزودش اللي علينا');
    expect(after.totalPurchases, 60);
    expect(after.totalPayments, 25);
  });
}
