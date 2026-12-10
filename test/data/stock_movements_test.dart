import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/inventory/data/datasources/stock_movements_local_datasource.dart';
import 'package:baseet/features/pos/data/datasources/pos_local_datasource.dart';
import 'package:baseet/features/pos/data/repositories/pos_repository_impl.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/purchases/data/datasources/purchases_local_datasource.dart';
import 'package:baseet/features/purchases/domain/entities/purchase.dart';
import 'package:baseet/features/returns/data/datasources/returns_local_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../domain/checkout_test.dart' show product;
import '../support/test_sale.dart';

/// نفس الوقت الثابت في الاختبارات، بس كل مستند بياخد id جديد
/// عشان الحركات التلاتة ميتصادموش في نفس المفتاح.
class SequencedContext implements OperationContext {
  int _counter = 0;
  @override
  DateTime now() => DateTime(2026, 10, 17, 12);
  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// السجل لازم يطابق المخزون: بيع بينقص، مرتجع بيزيد، شراء بيزيد،
/// وكل حركة معاها الرصيد اللي بعدها.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late ProcessCheckoutUseCase checkout;
  late ReturnsLocalDataSource returns;
  late PurchasesLocalDataSource purchases;
  late StockMovementsLocalDataSource movements;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    await openTestShift(db);
    database = AppDatabase.forTesting(db);
    // سياق واحد مشترك: العدّاد لازم يفضل ماشي على كل المستندات.
    final context = SequencedContext();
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
    purchases = PurchasesLocalDataSource(database, context);
    movements = StockMovementsLocalDataSource(database);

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
      'stockQuantity': 5,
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

  test(
    'sale, return and purchase leave a log that matches the stock',
    () async {
      // 1) بيع حبتين
      final sale = await checkout(
        saleParams(
          items: [CartItemEntity(product: product, quantity: 2)],
          paymentMethod: PaymentMethod.cash,
        ),
      );
      expect(sale.isRight(), isTrue);
      final order = (await db.query('orders')).single;

      // 2) مرتجع حبة
      await returns.createReturn(
        orderId: order['id'] as String,
        quantitiesByProduct: const {'p1': 1},
      );

      // 3) شراء حبتين
      final supplier = await purchases.createSupplier(name: 'مورد');
      await purchases.createPurchase(
        supplierId: supplier.id,
        lines: const [
          PurchaseDraftLine(productId: 'p1', quantity: 2, unitCost: 5),
        ],
        paidAmount: 10,
        paymentMethod: 'cash',
      );

      final rows = await movements.list();
      final chronological = rows.reversed.toList();

      // ignore: avoid_print
      print(
        'MOVEMENTS: ${chronological.map((m) => '${m.reason} ${m.quantity} '
            '(${m.referenceNumber}) -> ${m.balanceAfter}').join(' | ')}',
      );

      expect(chronological, hasLength(3));
      expect(chronological[0].reason, 'sale');
      expect(chronological[0].quantity, -2);
      expect(chronological[0].balanceAfter, 3);
      expect(chronological[1].reason, 'return');
      expect(chronological[1].quantity, 1);
      expect(chronological[1].balanceAfter, 4);
      expect(chronological[2].reason, 'purchase');
      expect(chronological[2].quantity, 2);
      expect(chronological[2].balanceAfter, 6);

      // المستندات: كل حركة مربوطة بالفاتورة اللي جابتها.
      expect(chronological[0].referenceNumber, 'INV-0001');
      expect(chronological[1].referenceNumber, 'RET-0001');
      expect(chronological[2].referenceNumber, 'PUR-0001');

      // السلسلة: كل رصيد = اللي قبله + الحركة، وآخر رصيد = مخزون الصنف.
      var balance = 5;
      for (final movement in chronological) {
        balance += movement.quantity;
        expect(movement.balanceAfter, balance);
      }
      final stock =
          (await db.query(
                'products',
                where: 'id = ?',
                whereArgs: ['p1'],
              )).single['stockQuantity']
              as int;
      expect(balance, stock, reason: 'آخر رصيد في السجل لازم يساوي المخزون');

      // فلترة بصنف واحد.
      expect((await movements.list(productId: 'p1')), hasLength(3));
      expect((await movements.list(productId: 'other')), isEmpty);
    },
  );
}
