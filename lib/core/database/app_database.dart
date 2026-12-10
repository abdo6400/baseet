import 'package:baseet/core/database/platform_database.dart';
import 'package:sqflite/sqflite.dart';
import 'package:baseet/core/database/demo_data.dart';

class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();

  factory AppDatabase() => _instance;
  AppDatabase._internal();

  /// Creates an isolated database wrapper for integration tests.
  AppDatabase.forTesting(Database database) : _db = database;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await init();
    return _db!;
  }

  Future<Database> init({bool seedIfEmpty = false}) async {
    final path = await configureDatabase();

    final db = await openDatabase(
      path,
      version: 8,
      onUpgrade: upgradeSchema,
      onCreate: (db, version) async {
        await createSchema(db);
        if (seedIfEmpty) {
          await _seedInitialData(db);
        }
      },
    );

    if (seedIfEmpty) {
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM products'),
      );
      if (count == null || count == 0) {
        await _seedInitialData(db);
      }
    }

    _db = db;
    return db;
  }

  /// بتضيف العمود لو مش موجود، عشان الترقية تشتغل على أي نسخة قديمة.
  static Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final exists = columns.any((row) => row['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'CREATE TABLE IF NOT EXISTS store_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
      );
    }
    if (oldVersion < 3) {
      await db.execute(_notificationsTable);
    }
    if (oldVersion < 4) {
      await db.execute(_returnsTables);
      await _addOrderStatusColumn(db);
    }
    if (oldVersion < 5) {
      await db.execute(_purchasesTables);
      await db.execute(_stockMovementsTable);
    }
    if (oldVersion < 6) {
      await db.execute(_stockMovementsTable);
    }
    // 7: الضريبة على الفاتورة والمرتجع.
    if (oldVersion < 7) {
      await _addColumnIfMissing(
        db,
        'orders',
        'taxAmount',
        'REAL NOT NULL DEFAULT 0',
      );
      await _addColumnIfMissing(
        db,
        'orders',
        'taxRate',
        'REAL NOT NULL DEFAULT 0',
      );
      await _addColumnIfMissing(
        db,
        'sales_returns',
        'taxAmount',
        'REAL NOT NULL DEFAULT 0',
      );
    }
    // 8: الموظفين والصلاحيات، الورديات، وسجل التدقيق. والفاتورة بقت
    // مربوطة بالوردية والموظف اللي باع، عشان «مين باع إيه» يبقى مسجّل.
    if (oldVersion < 8) {
      await db.execute(_staffTable);
      await db.execute(_shiftsTable);
      await db.execute(_auditTable);
      await _addColumnIfMissing(db, 'orders', 'shiftId', 'TEXT');
      await _addColumnIfMissing(db, 'orders', 'staffId', 'TEXT');
      await _addColumnIfMissing(db, 'orders', 'staffName', 'TEXT');
      await _addColumnIfMissing(db, 'sales_returns', 'shiftId', 'TEXT');
      await _addColumnIfMissing(db, 'sales_returns', 'staffId', 'TEXT');
      await _addColumnIfMissing(db, 'sales_returns', 'staffName', 'TEXT');
      await _addColumnIfMissing(db, 'debt_transactions', 'shiftId', 'TEXT');
      await _addColumnIfMissing(db, 'debt_transactions', 'staffId', 'TEXT');
      await _addColumnIfMissing(db, 'debt_transactions', 'staffName', 'TEXT');
      await _ensureOwnerStaff(db);
    }
  }

  /// أول موظف: صاحب المحل، بكل الصلاحيات ومن غير رقم سري، عشان البرنامج
  /// يشتغل من أول لحظة من غير ما حد يقف على شاشة قفل.
  static Future<void> _ensureOwnerStaff(DatabaseExecutor db) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM staff');
    final count = (rows.first['count'] as num?)?.toInt() ?? 0;
    if (count > 0) return;
    await db.insert('staff', {
      'id': 'staff_owner',
      'name': 'المدير',
      'role': 'owner',
      'permissions': '',
      'pinHash': null,
      'pinSalt': null,
      'isActive': 1,
      'phone': null,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  /// إشعارات التطبيق: كل إشعار ليه مفتاح فريد عشان ميتكررش.
  static const String _notificationsTable = '''
      CREATE TABLE IF NOT EXISTS notifications (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        severity TEXT NOT NULL,
        dedupeKey TEXT NOT NULL UNIQUE,
        createdAt TEXT NOT NULL,
        readAt TEXT
      )
    ''';

  /// مرتجعات الفواتير: مستند مرتجع برأس وسطور، مربوط بالفاتورة الأصلية.
  static const String _returnsTables = '''
      CREATE TABLE IF NOT EXISTS sales_returns (
        id TEXT PRIMARY KEY,
        returnNumber TEXT NOT NULL UNIQUE,
        orderId TEXT NOT NULL,
        invoiceNumber TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        taxAmount REAL NOT NULL DEFAULT 0,
        cashRefund REAL NOT NULL DEFAULT 0,
        debtReduction REAL NOT NULL DEFAULT 0,
        reason TEXT,
        isVoid INTEGER NOT NULL DEFAULT 0,
        shiftId TEXT,
        staffId TEXT,
        staffName TEXT
      );

      CREATE TABLE IF NOT EXISTS sales_return_items (
        id TEXT PRIMARY KEY,
        returnId TEXT NOT NULL,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unitPrice REAL NOT NULL
      )
    ''';

  /// حركة المخزون: كل دخول وخروج للبضاعة، بالرصيد اللي بعده.
  static const String _stockMovementsTable = '''
      CREATE TABLE IF NOT EXISTS stock_movements (
        id TEXT PRIMARY KEY,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        balanceAfter INTEGER NOT NULL,
        reason TEXT NOT NULL,
        referenceId TEXT NOT NULL,
        referenceNumber TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        note TEXT
      )
    ''';

  /// الموظفين: كل واحد له دور وصلاحيات، ورقم سري اختياري.
  static const String _staffTable = '''
      CREATE TABLE IF NOT EXISTS staff (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        permissions TEXT NOT NULL DEFAULT '',
        pinHash TEXT,
        pinSalt TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        phone TEXT,
        createdAt TEXT NOT NULL
      )
    ''';

  /// الورديات: كل وردية بتفتح برصيد نقدي، وبتتقفل بجرد فعلي، والفرق بينهم
  /// بيتسجل. الفواتير بتتربط بالوردية عشان نعرف كل وردية باعت إيه.
  static const String _shiftsTable = '''
      CREATE TABLE IF NOT EXISTS shifts (
        id TEXT PRIMARY KEY,
        staffId TEXT NOT NULL,
        staffName TEXT NOT NULL,
        openedAt TEXT NOT NULL,
        closedAt TEXT,
        openingCash REAL NOT NULL DEFAULT 0,
        countedCash REAL,
        expectedCash REAL,
        difference REAL,
        status TEXT NOT NULL DEFAULT 'open',
        closedByStaffId TEXT,
        closedByName TEXT,
        notes TEXT
      )
    ''';

  /// سجل التدقيق: كل عملية بتحصل في البرنامج بتتسجل هنا بمين عملها وامتى.
  /// السجل بيضيف بس، ومفيش تعديل أو حذف عليه من الواجهة.
  static const String _auditTable = '''
      CREATE TABLE IF NOT EXISTS audit_log (
        id TEXT PRIMARY KEY,
        at TEXT NOT NULL,
        staffId TEXT,
        staffName TEXT NOT NULL,
        action TEXT NOT NULL,
        entity TEXT NOT NULL,
        entityId TEXT,
        description TEXT NOT NULL,
        amount REAL,
        reference TEXT
      );

      CREATE INDEX IF NOT EXISTS idx_audit_at ON audit_log(at DESC);
      CREATE INDEX IF NOT EXISTS idx_audit_action ON audit_log(action)
    ''';

  /// المشتريات والموردين: مورد، فاتورة شراء برأس وسطور، ودفعات الموردين.
  static const String _purchasesTables = '''
      CREATE TABLE IF NOT EXISTS suppliers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        notes TEXT,
        totalDebt REAL NOT NULL DEFAULT 0.0,
        createdAt TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS purchases (
        id TEXT PRIMARY KEY,
        purchaseNumber TEXT NOT NULL UNIQUE,
        supplierId TEXT NOT NULL,
        supplierName TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        paidAmount REAL NOT NULL,
        remainingAmount REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        notes TEXT
      );

      CREATE TABLE IF NOT EXISTS purchase_items (
        id TEXT PRIMARY KEY,
        purchaseId TEXT NOT NULL,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unitCost REAL NOT NULL
      );

      CREATE TABLE IF NOT EXISTS supplier_payments (
        id TEXT PRIMARY KEY,
        supplierId TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT
      )
    ''';

  static Future<void> _addOrderStatusColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(orders)');
    final hasStatus = columns.any((column) => column['name'] == 'status');
    if (!hasStatus) {
      await db.execute(
        "ALTER TABLE orders ADD COLUMN status TEXT NOT NULL DEFAULT 'completed'",
      );
    }
  }

  static Future<void> createSchema(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS store_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute(_notificationsTable);
    // 1. Categories
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        iconName TEXT NOT NULL,
        colorHex TEXT
      )
    ''');

    // 2. Products
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        barcode TEXT NOT NULL UNIQUE,
        categoryId TEXT NOT NULL,
        categoryName TEXT NOT NULL,
        buyPrice REAL NOT NULL,
        sellPrice REAL NOT NULL,
        stockQuantity INTEGER NOT NULL,
        minStockLimit INTEGER NOT NULL DEFAULT 3,
        imageUrl TEXT
      )
    ''');

    // 3. Customers
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        totalDebt REAL NOT NULL DEFAULT 0.0,
        creditLimit REAL NOT NULL DEFAULT 3000.0,
        lastPaymentDate TEXT,
        address TEXT,
        notes TEXT,
        status TEXT NOT NULL
      )
    ''');

    // 4. Debt Transactions
    await db.execute('''
      CREATE TABLE debt_transactions (
        id TEXT PRIMARY KEY,
        customerId TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        remainingBalance REAL NOT NULL,
        receiptPath TEXT,
        shiftId TEXT,
        staffId TEXT
      )
    ''');

    // 5. Orders
    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        invoiceNumber TEXT NOT NULL UNIQUE,
        totalAmount REAL NOT NULL,
        paidAmount REAL NOT NULL,
        remainingAmount REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        customerId TEXT,
        customerName TEXT,
        createdAt TEXT NOT NULL,
        notes TEXT,
        receiptPath TEXT,
        taxAmount REAL NOT NULL DEFAULT 0,
        taxRate REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'completed',
        shiftId TEXT,
        staffId TEXT,
        staffName TEXT
      )
    ''');

    await db.execute(_returnsTables);
    await db.execute(_purchasesTables);
    await db.execute(_stockMovementsTable);
    await db.execute(_staffTable);
    await db.execute(_shiftsTable);
    await db.execute(_auditTable);

    // 6. Order Items
    await db.execute('''
      CREATE TABLE order_items (
        id TEXT PRIMARY KEY,
        orderId TEXT NOT NULL,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        categoryName TEXT NOT NULL,
        buyPrice REAL NOT NULL,
        sellPrice REAL NOT NULL,
        quantity INTEGER NOT NULL,
        customPrice REAL NOT NULL
      )
    ''');

    // صاحب المحل بيتزرع مع أول إنشاء للجداول، فالبرنامج يشتغل من أول لحظة.
    await _ensureOwnerStaff(db);
  }

  Future<void> _seedInitialData(DatabaseExecutor db) async {
    final batch = db.batch();

    // Seed Categories
    for (final cat in BaseetMockData.initialCategories) {
      batch.insert(
          'categories',
          {
            'id': cat.id,
            'name': cat.name,
            'iconName': cat.iconName,
            'colorHex': cat.colorHex,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // الكميات المبيعة في الفواتير التجريبية بتتخصم من المخزون اللي فاضل.
    final soldQuantities = <String, int>{};
    for (final order in BaseetMockData.initialOrders) {
      for (final line in (order['lines'] as List)) {
        final product =
            BaseetMockData.initialProducts[line['productIndex'] as int];
        soldQuantities[product.id] =
            (soldQuantities[product.id] ?? 0) + (line['quantity'] as int);
      }
    }

    // Seed Products
    for (final prod in BaseetMockData.initialProducts) {
      final remainingStock =
          prod.stockQuantity - (soldQuantities[prod.id] ?? 0);
      batch.insert(
          'products',
          {
            'id': prod.id,
            'name': prod.name,
            'barcode': prod.barcode,
            'categoryId': prod.categoryId,
            'categoryName': prod.categoryName,
            'buyPrice': prod.buyPrice,
            'sellPrice': prod.sellPrice,
            'stockQuantity': remainingStock < 0 ? 0 : remainingStock,
            'minStockLimit': prod.minStockLimit,
            'imageUrl': prod.imageUrl,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Seed Customers
    for (final cust in BaseetMockData.initialCustomers) {
      batch.insert(
          'customers',
          {
            'id': cust.id,
            'name': cust.name,
            'phone': cust.phone,
            'totalDebt': cust.totalDebt,
            'creditLimit': cust.creditLimit,
            'lastPaymentDate': cust.lastPaymentDate?.toIso8601String(),
            'address': cust.address,
            'notes': cust.notes,
            'status': cust.status.name,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Seed Transactions
    for (final tx in BaseetMockData.initialTransactions) {
      batch.insert(
          'debt_transactions',
          {
            'id': tx.id,
            'customerId': tx.customerId,
            'type': tx.type.name,
            'amount': tx.amount,
            'date': tx.date.toIso8601String(),
            'notes': tx.notes,
            'remainingBalance': tx.remainingBalance,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Seed Orders + Order Items (فواتير مكتملة تغذي شاشة المبيعات والتقارير)
    for (final order in BaseetMockData.initialOrders) {
      final customerIndex = order['customerIndex'] as int?;
      final customer = customerIndex == null
          ? null
          : BaseetMockData.initialCustomers[customerIndex];
      var total = 0.0;
      final items = <Map<String, Object?>>[];
      for (final line in (order['lines'] as List)) {
        final product =
            BaseetMockData.initialProducts[line['productIndex'] as int];
        final quantity = line['quantity'] as int;
        final lineTotal = product.sellPrice * quantity;
        total += lineTotal;
        items.add({
          'id': '${order['id']}_${items.length + 1}',
          'orderId': order['id'],
          'productId': product.id,
          'productName': product.name,
          'categoryName': product.categoryName,
          'buyPrice': product.buyPrice,
          'sellPrice': product.sellPrice,
          'quantity': quantity,
          'customPrice': product.sellPrice,
        });
      }
      final paid = total * (order['paidRatio'] as double);
      batch.insert(
          'orders',
          {
            'id': order['id'],
            'invoiceNumber': order['number'],
            'totalAmount': total,
            'paidAmount': paid,
            'remainingAmount': total - paid,
            'paymentMethod': customer == null ? 'cash' : 'credit',
            'customerId': customer?.id,
            'customerName': customer?.name,
            'createdAt': DateTime.now()
                .subtract(Duration(days: order['daysAgo'] as int))
                .toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (final item in items) {
        batch.insert(
          'order_items',
          item,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }

    // اسم المتجر التجريبي: بيظهر في الهيدر وعلى الفاتورة المطبوعة.
    batch.insert(
        'store_settings',
        {
          'key': 'name',
          'value': 'بقالة النور',
        },
        conflictAlgorithm: ConflictAlgorithm.replace);

    await batch.commit(noResult: true);
  }

  /// [withinTransaction] بيتنفّذ جوه نفس المعاملة، عشان سطر سجل التدقيق
  /// يتكتب مع المسح نفسه: يا الاتنين يحصلوا، يا ولا واحد فيهم.
  Future<void> clearAllData({
    Future<void> Function(Transaction txn)? withinTransaction,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('order_items');
      await txn.delete('orders');
      await txn.delete('debt_transactions');
      await txn.delete('customers');
      await txn.delete('products');
      await txn.delete('categories');
      await withinTransaction?.call(txn);
    });
  }

  Future<void> reseedDemoData({
    Future<void> Function(Transaction txn)? withinTransaction,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in [
        'order_items',
        'orders',
        'debt_transactions',
        'customers',
        'products',
        'categories',
      ]) {
        await txn.delete(table);
      }
      await _seedInitialData(txn);
      await withinTransaction?.call(txn);
    });
  }
}
