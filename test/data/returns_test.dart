import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/returns/data/datasources/returns_local_datasource.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:baseet/core/services/operation_context.dart';

/// سياق ثابت الوقت وبيرقم المعرّفات، عشان كل مستند ياخد id مختلف.
class SequentialContext implements OperationContext {
  SequentialContext(this._now);
  final DateTime _now;
  int _counter = 0;

  @override
  DateTime now() => _now;

  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// المرتجع لازم يظبط التلاتة مع بعض: المخزون، مديونية العميل، وحالة الفاتورة.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late ReturnsLocalDataSource returns;

  setUp(() async {
    // ملف مؤقت لكل اختبار عشان مفيش بيانات بتتسرّب من اختبار لاختبار.
    final dir = Directory.systemTemp.createTempSync('baseet_returns');
    db = await databaseFactoryFfi.openDatabase('${dir.path}/test.db');
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    returns = ReturnsLocalDataSource(
      database,
      SequentialContext(DateTime(2026, 12, 7, 10)),
    );

    await db.insert('categories', {
      'id': 'c1',
      'name': 'Food',
      'iconName': 'grid',
    });
    for (final product in [
      {'id': 'p1', 'name': 'Milk', 'barcode': '1', 'stock': 8, 'price': 50.0},
      {'id': 'p2', 'name': 'Rice', 'barcode': '2', 'stock': 5, 'price': 35.0},
    ]) {
      await db.insert('products', {
        'id': product['id'],
        'name': product['name'],
        'barcode': product['barcode'],
        'categoryId': 'c1',
        'categoryName': 'Food',
        'buyPrice': 30.0,
        'sellPrice': product['price'],
        'stockQuantity': product['stock'],
        'minStockLimit': 2,
      });
    }
    await db.insert('customers', {
      'id': 'cst1',
      'name': 'أحمد',
      'phone': '0100',
      'totalDebt': 135.0,
      'creditLimit': 3000.0,
      'status': 'regular',
    });
    await db.insert('orders', {
      'id': 'o1',
      'invoiceNumber': 'INV-9001',
      'totalAmount': 135.0,
      'paidAmount': 0.0,
      'remainingAmount': 135.0,
      'paymentMethod': 'debt',
      'customerId': 'cst1',
      'customerName': 'أحمد',
      'createdAt': DateTime(2026, 12, 7, 10).toIso8601String(),
    });
    for (final item in [
      {'id': 'i1', 'productId': 'p1', 'name': 'Milk', 'qty': 2, 'price': 50.0},
      {'id': 'i2', 'productId': 'p2', 'name': 'Rice', 'qty': 1, 'price': 35.0},
    ]) {
      await db.insert('order_items', {
        'id': item['id'],
        'orderId': 'o1',
        'productId': item['productId'],
        'productName': item['name'],
        'categoryName': 'Food',
        'buyPrice': 30.0,
        'sellPrice': item['price'],
        'quantity': item['qty'],
        'customPrice': item['price'],
      });
    }
  });

  tearDown(() async => db.close());

  Future<int> stockOf(String id) async =>
      (await db.query(
            'products',
            where: 'id = ?',
            whereArgs: [id],
          )).single['stockQuantity']
          as int;

  Future<double> debtOf(String id) async =>
      ((await db.query(
                'customers',
                where: 'id = ?',
                whereArgs: [id],
              )).single['totalDebt']
              as num)
          .toDouble();

  Future<Map<String, Object?>> orderRow() async =>
      (await db.query('orders', where: 'id = ?', whereArgs: ['o1'])).single;

  test('partial return puts stock back and cuts the customer debt', () async {
    final result = await returns.createReturn(
      orderId: 'o1',
      quantitiesByProduct: {'p1': 1},
      reason: 'علبة مفتوحة',
    );

    expect(result.totalAmount, 50.0);
    expect(result.debtReduction, 50.0);
    expect(result.cashRefund, 0.0);
    expect(await stockOf('p1'), 9, reason: 'المخزون مارجعش');
    expect(await debtOf('cst1'), 85.0, reason: 'مديونية العميل متظبطتش');
    final order = await orderRow();
    expect((order['remainingAmount'] as num).toDouble(), 85.0);
    expect(order['status'], 'partial_return');

    final ledger = await db.query(
      'debt_transactions',
      where: 'customerId = ?',
      whereArgs: ['cst1'],
    );
    expect(ledger, hasLength(1));
    expect(ledger.single['type'], 'saleReturn');
    expect((ledger.single['amount'] as num).toDouble(), 50.0);
  });

  test('void returns everything that is left and closes the invoice', () async {
    await returns.createReturn(orderId: 'o1', quantitiesByProduct: {'p1': 1});
    final result = await returns.createReturn(
      orderId: 'o1',
      quantitiesByProduct: const {},
      isVoid: true,
    );

    // الباقي: حبة لبن + حبة رز = 85
    expect(result.totalAmount, 85.0);
    expect(await stockOf('p1'), 10);
    expect(await stockOf('p2'), 6);
    expect(await debtOf('cst1'), 0.0);
    final order = await orderRow();
    expect(order['status'], 'void');
    expect((order['remainingAmount'] as num).toDouble(), 0.0);
  });

  test('cannot return more than what was sold, or void twice', () async {
    await expectLater(
      returns.createReturn(orderId: 'o1', quantitiesByProduct: {'p1': 5}),
      throwsA(isA<Exception>()),
    );

    await returns.createReturn(
      orderId: 'o1',
      quantitiesByProduct: const {},
      isVoid: true,
    );
    await expectLater(
      returns.createReturn(
        orderId: 'o1',
        quantitiesByProduct: const {},
        isVoid: true,
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('a cash sale refunds cash instead of touching debt', () async {
    await db.update(
      'orders',
      {'paymentMethod': 'cash', 'paidAmount': 135.0, 'remainingAmount': 0.0},
      where: 'id = ?',
      whereArgs: ['o1'],
    );
    final result = await returns.createReturn(
      orderId: 'o1',
      quantitiesByProduct: {'p2': 1},
    );

    expect(result.cashRefund, 35.0);
    expect(result.debtReduction, 0.0);
    expect(
      await debtOf('cst1'),
      135.0,
      reason: 'البيع النقدي مالوش دعوة بالمديونية',
    );
    expect(await stockOf('p2'), 6);
  });
}
