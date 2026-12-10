import 'dart:io';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/purchases/data/datasources/purchases_local_datasource.dart';
import 'package:baseet/features/purchases/data/repositories/purchases_repository_impl.dart';
import 'package:baseet/features/purchases/domain/entities/purchase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FixedContext implements OperationContext {
  FixedContext(this._now);
  final DateTime _now;
  int _counter = 0;

  @override
  DateTime now() => _now;

  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// فاتورة الشراء لازم تظبط التلاتة مع بعض: المخزون، التكلفة، واللي علينا للمورد.
void main() {
  sqfliteFfiInit();
  late Database db;
  late PurchasesLocalDataSource purchases;
  late PurchasesRepositoryImpl repository;

  setUp(() async {
    final dir = Directory.systemTemp.createTempSync('baseet_purchases');
    db = await databaseFactoryFfi.openDatabase('${dir.path}/test.db');
    await AppDatabase.createSchema(db);
    final database = AppDatabase.forTesting(db);
    purchases = PurchasesLocalDataSource(
      database,
      FixedContext(DateTime(2026, 12, 7)),
    );
    repository = PurchasesRepositoryImpl(purchases);

    await db.insert('categories', {
      'id': 'c1',
      'name': 'بقالة',
      'iconName': 'grid',
    });
    await db.insert('products', {
      'id': 'p1',
      'name': 'لبن',
      'barcode': '1',
      'categoryId': 'c1',
      'categoryName': 'بقالة',
      'buyPrice': 30.0,
      'sellPrice': 50.0,
      'stockQuantity': 5,
      'minStockLimit': 2,
    });
    await db.insert('products', {
      'id': 'p2',
      'name': 'رز',
      'barcode': '2',
      'categoryId': 'c1',
      'categoryName': 'بقالة',
      'buyPrice': 20.0,
      'sellPrice': 35.0,
      'stockQuantity': 4,
      'minStockLimit': 2,
    });
  });

  tearDown(() async => db.close());

  Future<Map<String, Object?>> product(String id) async =>
      (await db.query('products', where: 'id = ?', whereArgs: [id])).single;

  test(
    'فاتورة آجلة: المخزون بيزيد، التكلفة بتتحدث، والباقي بيتسجل على المورد',
    () async {
      final supplier = await purchases.createSupplier(
        name: 'شركة الألبان',
        phone: '022345',
        notes: 'بيوصل يوم الحد',
      );

      final purchase = await purchases.createPurchase(
        supplierId: supplier.id,
        lines: const [
          PurchaseDraftLine(productId: 'p1', quantity: 10, unitCost: 40),
          PurchaseDraftLine(productId: 'p2', quantity: 5, unitCost: 22),
        ],
        paidAmount: 250,
        paymentMethod: 'debt',
        notes: 'بضاعة الشهر',
      );

      expect(purchase.purchaseNumber, 'PUR-0001');
      expect(purchase.totalAmount, 510);
      expect(purchase.paidAmount, 250);
      expect(purchase.remainingAmount, 260);
      expect(purchase.lines.length, 2);

      // المخزون زاد بالكمية، وسعر آخر شراء بقى التكلفة.
      expect((await product('p1'))['stockQuantity'], 15);
      expect((await product('p1'))['buyPrice'], 40.0);
      expect((await product('p2'))['stockQuantity'], 9);
      expect((await product('p2'))['buyPrice'], 22.0);

      // اللي علينا للمورد = الباقي بس.
      final after = (await purchases.suppliers()).single;
      expect(after.totalDebt, 260);
      expect(await purchases.totalSupplierDebt(), 260);
    },
  );

  test('فاتورة كاش مش بتزود اللي علينا، ودفعة المورد بتقلله', () async {
    final supplier = await purchases.createSupplier(name: 'مورد الرز');
    await purchases.createPurchase(
      supplierId: supplier.id,
      lines: const [
        PurchaseDraftLine(productId: 'p2', quantity: 2, unitCost: 20),
      ],
      paidAmount: 40,
      paymentMethod: 'cash',
    );
    expect((await purchases.suppliers()).single.totalDebt, 0);

    await purchases.createPurchase(
      supplierId: supplier.id,
      lines: const [
        PurchaseDraftLine(productId: 'p2', quantity: 5, unitCost: 20),
      ],
      paidAmount: 0,
      paymentMethod: 'debt',
    );
    expect((await purchases.suppliers()).single.totalDebt, 100);

    final paid = await purchases.paySupplier(
      supplierId: supplier.id,
      amount: 60,
    );
    expect(paid.totalDebt, 40);
    expect((await purchases.suppliers()).single.totalDebt, 40);
  });

  test('الأخطاء بتترفض من غير ما تلمس المخزون', () async {
    final supplier = await purchases.createSupplier(name: 'مورد');
    final before = (await product('p1'))['stockQuantity'];

    // مفيش أصناف.
    expect(
      (await repository.createPurchase(
        supplierId: supplier.id,
        lines: const [],
        paidAmount: 0,
        paymentMethod: 'debt',
      ))
          .isLeft(),
      isTrue,
    );
    // كاش ومش دافع الكل.
    expect(
      (await repository.createPurchase(
        supplierId: supplier.id,
        lines: const [
          PurchaseDraftLine(productId: 'p1', quantity: 1, unitCost: 10),
        ],
        paidAmount: 5,
        paymentMethod: 'cash',
      ))
          .isLeft(),
      isTrue,
    );
    // كمية صفر.
    expect(
      (await repository.createPurchase(
        supplierId: supplier.id,
        lines: const [
          PurchaseDraftLine(productId: 'p1', quantity: 0, unitCost: 10),
        ],
        paidAmount: 0,
        paymentMethod: 'debt',
      ))
          .isLeft(),
      isTrue,
    );
    // صنف مش موجود.
    expect(
      (await repository.createPurchase(
        supplierId: supplier.id,
        lines: const [
          PurchaseDraftLine(productId: 'ghost', quantity: 1, unitCost: 10),
        ],
        paidAmount: 0,
        paymentMethod: 'debt',
      ))
          .isLeft(),
      isTrue,
    );
    // مورد مش موجود.
    expect(
      (await repository.createPurchase(
        supplierId: 'ghost',
        lines: const [
          PurchaseDraftLine(productId: 'p1', quantity: 1, unitCost: 10),
        ],
        paidAmount: 0,
        paymentMethod: 'debt',
      ))
          .isLeft(),
      isTrue,
    );
    // دفعة أكبر من اللي عليه.
    expect(
      (await repository.paySupplier(
        supplierId: supplier.id,
        amount: 100,
      ))
          .isLeft(),
      isTrue,
    );
    // اسم مورد فاضي.
    expect((await repository.createSupplier(name: '  ')).isLeft(), isTrue);

    expect((await product('p1'))['stockQuantity'], before);
    expect(await db.query('purchases'), isEmpty);
    expect((await purchases.suppliers()).single.totalDebt, 0);
  });
}
