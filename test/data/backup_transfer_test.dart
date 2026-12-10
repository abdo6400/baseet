import 'dart:convert';
import 'dart:io';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/features/business/data/datasources/business_local_datasource.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/device_transfer/data/datasources/backup_datasource.dart';
import 'package:baseet/features/device_transfer/data/datasources/local_transfer.dart';
import 'package:baseet/features/inventory/data/datasources/inventory_local_datasource.dart';
import 'package:baseet/features/catalog/data/models/product_model.dart';
import 'package:baseet/features/debt_ledger/data/datasources/debt_local_datasource.dart';
import 'package:baseet/features/debt_ledger/data/models/customer_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../domain/checkout_test.dart' show FixedContext, product;
import '../support/audit_test_context.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late Directory folder;
  late AppDatabase database;
  late BackupDataSource backup;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    folder = await Directory.systemTemp.createTemp('baseet-transfer-test-');
    backup = BackupDataSource(database, folder);
  });
  tearDown(() async {
    await db.close();
    // This test owns the directory returned by createTemp; no user data exists here.
    await folder.delete(recursive: true);
  });

  test('مفاتيح التفعيل مابتطلعش في النسخة ومابتتمسحش في الرجوع', () async {
    await db.insert('store_settings', {'key': 'name', 'value': 'My shop'});
    await db.insert('store_settings', {
      'key': 'license_device_id',
      'value': 'abc123def456abc1',
    });
    await db.insert('store_settings', {'key': 'license_code', 'value': 'CODE'});
    final snapshot = await backup.export();
    final contents = snapshot.contents;
    expect(contents.contains('license_device_id'), isFalse);
    expect(contents.contains('license_code'), isFalse);
    expect(contents.contains('My shop'), isTrue);
    // الرجوع على نفس الجهاز مابيمسحش التفعيل.
    await backup.restore(snapshot);
    final rows = await db.query(
      'store_settings',
      where: 'key = ?',
      whereArgs: ['license_device_id'],
    );
    expect(rows, hasLength(1));
  });

  test('النسخة الاحتياطية والاسترجاع بيتسجلوا في سجل التدقيق', () async {
    backup = BackupDataSource(
      database,
      folder,
      AuditRecorder(AuditTestContext(), MutableActorContext()),
    );
    final snapshot = await backup.export();
    final exported = await db
        .query('audit_log', where: 'action = ?', whereArgs: ['backupExported']);
    expect(exported, hasLength(1));
    await backup.restore(snapshot);
    // الاسترجاع بيستبدل الجداول كلها بجداول الملف، فسطر الاسترجاع نفسه هو
    // اللي بيفضل في السجل بعد العملية.
    final rows = await db.query('audit_log');
    expect(rows.map((row) => row['action']), ['backupRestored']);
  });

  test('backup roundtrip restores data and store name atomically', () async {
    await db.insert('categories', {
      'id': 'c1',
      'name': 'Food',
      'iconName': 'grid',
    });
    final inventory = InventoryLocalDataSourceImpl(database: database);
    await inventory.addProduct(ProductModel.fromEntity(product));
    final business = BusinessLocalDataSource(database, FixedContext());
    await business.saveStoreInfo(
      name: 'My shop',
      phone: '0100',
      address: 'Cairo',
    );
    final snapshot = await backup.export();
    expect(snapshot.products, 1);
    await business.saveProduct(
      product.copyWith(stockQuantity: 2, sellPrice: 11),
    );
    await backup.restore(snapshot);
    final loaded = await business.load();
    expect(loaded.storeName, 'My shop');
    expect(loaded.products.single.stockQuantity, 5);
    expect(loaded.products.single.sellPrice, 10);
    expect(
      await File('${folder.path}/before-transfer.baseet').exists(),
      isTrue,
    );
  });

  test('receipt bytes move to a local managed path on restore', () async {
    final receipt = File('${folder.path}/original.png');
    await receipt.writeAsBytes([137, 80, 78, 71]);
    await db.insert('orders', {
      'id': 'o1',
      'invoiceNumber': 'INV1',
      'totalAmount': 0,
      'paidAmount': 0,
      'remainingAmount': 0,
      'paymentMethod': 'cash',
      'createdAt': '2026-10-17T12:00:00',
      'receiptPath': receipt.path,
    });
    final snapshot = await backup.export();
    expect(
      snapshot.contents,
      isNot(contains(receipt.path.replaceAll('\\', '\\\\'))),
    );
    await backup.restore(snapshot);
    final restored = (await db.query('orders')).single['receiptPath'] as String;
    expect(restored, isNot(receipt.path));
    expect(await File(restored).readAsBytes(), [137, 80, 78, 71]);
  });

  test('backup carries purchases, returns and stock movements', () async {
    await db.insert('categories', {
      'id': 'c1',
      'name': 'Food',
      'iconName': 'grid',
    });
    await db.insert('products', {
      'id': 'p1',
      'name': 'Oil',
      'barcode': '111',
      'categoryId': 'c1',
      'categoryName': 'Food',
      'buyPrice': 8.0,
      'sellPrice': 10.0,
      'stockQuantity': 4,
      'minStockLimit': 2,
    });
    await db.insert('orders', {
      'id': 'o1',
      'invoiceNumber': 'INV1',
      'totalAmount': 20.0,
      'paidAmount': 20.0,
      'remainingAmount': 0.0,
      'paymentMethod': 'cash',
      'createdAt': '2026-12-01T10:00:00',
    });
    await db.insert('sales_returns', {
      'id': 'r1',
      'returnNumber': 'RET1',
      'orderId': 'o1',
      'invoiceNumber': 'INV1',
      'createdAt': '2026-12-01T11:00:00',
      'totalAmount': 10.0,
    });
    await db.insert('sales_return_items', {
      'id': 'ri1',
      'returnId': 'r1',
      'productId': 'p1',
      'productName': 'Oil',
      'quantity': 1,
      'unitPrice': 10.0,
    });
    await db.insert('stock_movements', {
      'id': 'm1',
      'productId': 'p1',
      'productName': 'Oil',
      'quantity': 1,
      'balanceAfter': 4,
      'reason': 'return',
      'referenceId': 'r1',
      'referenceNumber': 'RET1',
      'createdAt': '2026-12-01T11:00:00',
    });
    await db.insert('suppliers', {
      'id': 's1',
      'name': 'Supplier',
      'createdAt': '2026-12-01T09:00:00',
    });
    await db.insert('purchases', {
      'id': 'pu1',
      'purchaseNumber': 'PUR1',
      'supplierId': 's1',
      'supplierName': 'Supplier',
      'totalAmount': 80.0,
      'paidAmount': 50.0,
      'remainingAmount': 30.0,
      'paymentMethod': 'cash',
      'createdAt': '2026-12-01T09:30:00',
    });
    await db.insert('purchase_items', {
      'id': 'pui1',
      'purchaseId': 'pu1',
      'productId': 'p1',
      'productName': 'Oil',
      'quantity': 10,
      'unitCost': 8.0,
    });
    await db.insert('supplier_payments', {
      'id': 'sp1',
      'supplierId': 's1',
      'amount': 50.0,
      'date': '2026-12-01T09:31:00',
    });

    final snapshot = await backup.export();
    // بنفضّي كل حاجة زي جهاز جديد، وبعدين نرجّع النسخة.
    for (final table in BackupDataSource.tables.reversed) {
      await db.delete(table);
    }
    await backup.restore(snapshot);

    expect((await db.query('purchases')).single['totalAmount'], 80.0);
    expect((await db.query('purchase_items')).single['quantity'], 10);
    expect((await db.query('suppliers')).single['id'], 's1');
    expect((await db.query('supplier_payments')).single['amount'], 50.0);
    expect((await db.query('sales_returns')).single['returnNumber'], 'RET1');
    expect((await db.query('sales_return_items')).single['quantity'], 1);
    expect((await db.query('stock_movements')).single['reason'], 'return');
  });

  test('a version 2 backup still opens and restores', () async {
    await db.insert('categories', {
      'id': 'c1',
      'name': 'Food',
      'iconName': 'grid',
    });
    final data =
        jsonDecode((await backup.export()).contents) as Map<String, dynamic>;
    // نسخة قديمة: 7 جداول بس ورقم إصدار 2.
    data['version'] = 2;
    final rows = data['tables'] as Map<String, dynamic>;
    for (final table in BackupDataSource.tables) {
      if (!BackupDataSource.legacyTables.contains(table)) rows.remove(table);
    }
    final snapshot = backup.inspect(jsonEncode(data));
    await backup.restore(snapshot);
    expect((await db.query('categories')).single['id'], 'c1');
    expect(await db.query('purchases'), isEmpty);
  });

  test(
    'invalid schema and orphaned records are rejected without changes',
    () async {
      final snapshot = await backup.export();
      final data = jsonDecode(snapshot.contents) as Map<String, dynamic>;
      data['tables']['products'] = [
        {'id': 'bad', 'categoryId': 'missing'},
      ];
      expect(
        () => backup.inspect(jsonEncode(data)),
        throwsA(isA<ValidationException>()),
      );
      expect(await db.query('products'), isEmpty);
      data['version'] = 900;
      expect(
        () => backup.inspect(jsonEncode(data)),
        throwsA(isA<ValidationException>()),
      );
    },
  );

  test(
    'unknown columns trigger rollback and preserve current records',
    () async {
      final business = BusinessLocalDataSource(database, FixedContext());
      await business.saveStoreInfo(name: 'Keep me', phone: '', address: '');
      final data =
          jsonDecode((await backup.export()).contents) as Map<String, dynamic>;
      data['tables']['store_settings'][0]['unknown'] = 'bad';
      final snapshot = backup.inspect(jsonEncode(data));
      await expectLater(
        backup.restore(snapshot),
        throwsA(isA<ValidationException>()),
      );
      expect((await business.load()).storeName, 'Keep me');
    },
  );

  test('first product creates its default category without setup', () async {
    final inventory = InventoryLocalDataSourceImpl(database: database);
    await inventory.addProduct(
      ProductModel.fromEntity(
        product.copyWith(categoryId: 'general', categoryName: 'general'),
      ),
    );
    expect((await db.query('categories')).single['id'], 'general');
    expect((await backup.export()).products, 1);
  });

  test(
    'previous customer debt is saved with an opening ledger entry',
    () async {
      final debt = DebtLocalDataSourceImpl(
        database: database,
        context: FixedContext(),
      );
      await debt.addCustomer(
        const CustomerModel(
          id: 'customer',
          name: 'Customer',
          phone: '',
          totalDebt: 25,
        ),
      );
      final transactions = await debt.getCustomerTransactions('customer');
      expect(transactions.single.amount, 25);
      expect(transactions.single.remainingBalance, 25);
      expect((await debt.getCustomerById('customer')).totalDebt, 25);
    },
  );

  test(
    'version one migration preserves products and adds store settings',
    () async {
      await db.execute('DROP TABLE store_settings');
      await db.insert('categories', {
        'id': 'keep',
        'name': 'Keep',
        'iconName': 'grid',
      });
      await AppDatabase.upgradeSchema(db, 1, 2);
      expect((await db.query('categories')).single['id'], 'keep');
      expect(await db.query('store_settings'), isEmpty);
    },
  );

  test('QR session transfers encrypted data over real local HTTP', () async {
    final server = LocalTransfer();
    final receiver = LocalTransfer();
    addTearDown(server.stop);
    addTearDown(receiver.stop);
    const contents = '{"private":"customer details"}';
    final session = await server.start(contents, testHost: '127.0.0.1');
    final code = Uri.parse(session.code);
    expect(session.expiresAt.isAfter(DateTime.now()), isTrue);
    expect(
      await receiver.receive(session.code, allowLoopbackForTesting: true),
      contents,
    );
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request = await client.getUrl(
      Uri(
        scheme: 'http',
        host: '127.0.0.1',
        port: int.parse(code.queryParameters['port']!),
        path: '/${code.queryParameters['id']}',
      ),
    );
    final response = await request.close();
    expect(response.statusCode, HttpStatus.forbidden);
    expect(
      await utf8.decoder.bind(response).join(),
      isNot(contains('customer details')),
    );
    await server.stop();
    await expectLater(
      receiver.receive(session.code, allowLoopbackForTesting: true),
      throwsA(isA<SocketException>()),
    );
  });

  test(
    'connection parser rejects arbitrary external hosts and malformed codes',
    () async {
      final transfer = LocalTransfer();
      expect(LocalTransfer.privateHost('192.168.1.10'), isTrue);
      expect(LocalTransfer.privateHost('8.8.8.8'), isFalse);
      await expectLater(
        transfer.receive('https://example.com'),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        transfer.receive('baseet://transfer?host=8.8.8.8&port=80&id=123'),
        throwsA(isA<ValidationException>()),
      );
    },
  );
}
