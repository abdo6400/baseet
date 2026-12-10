import 'package:sqflite/sqflite.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/core/services/operation_context.dart';

import '../../domain/entities/purchase.dart';

import 'package:baseet/features/inventory/data/datasources/stock_movement_recorder.dart';

import '../../domain/entities/supplier.dart';
import '../../domain/entities/supplier_statement.dart';

import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';

/// المشتريات والموردين: فاتورة الشراء بتزود المخزون، وبتحدّث تكلفة الصنف،
/// وبتسجّل اللي علينا للمورد لو مش دافعها كاش.
class PurchasesLocalDataSource {
  final AppDatabase database;
  final OperationContext clock;
  PurchasesLocalDataSource(this.database, this.clock, [this.audit]);

  /// اختياري عشان الاختبارات والاستخدام القديم يفضل شغال.
  final AuditRecorder? audit;

  Future<List<Supplier>> suppliers() async {
    final db = await database.database;
    final rows = await db.query('suppliers', orderBy: 'name ASC');
    return rows.map(_supplierFromMap).toList();
  }

  Future<Supplier> createSupplier({
    required String name,
    String? phone,
    String? notes,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const ValidationException(message: 'validation.invalid_supplier');
    }
    final db = await database.database;
    final supplier = Supplier(
      id: clock.newId('sup'),
      name: cleanName,
      totalDebt: 0,
      createdAt: clock.now(),
      phone: _clean(phone),
      notes: _clean(notes),
    );
    await db.insert('suppliers', {
      'id': supplier.id,
      'name': supplier.name,
      'phone': supplier.phone,
      'notes': supplier.notes,
      'totalDebt': 0.0,
      'createdAt': supplier.createdAt.toIso8601String(),
    });
    return supplier;
  }

  Future<Supplier> updateSupplier({
    required String id,
    required String name,
    String? phone,
    String? notes,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const ValidationException(message: 'validation.invalid_supplier');
    }
    final db = await database.database;
    final changed = await db.update(
      'suppliers',
      {'name': cleanName, 'phone': _clean(phone), 'notes': _clean(notes)},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) {
      throw const ValidationException(message: 'validation.supplier_missing');
    }
    return (await suppliers()).firstWhere((supplier) => supplier.id == id);
  }

  Future<List<Purchase>> purchases({int limit = 100}) async {
    final db = await database.database;
    final rows = await db.query(
      'purchases',
      orderBy: 'createdAt DESC',
      limit: limit,
    );
    if (rows.isEmpty) return const [];
    final itemRows = await db.query('purchase_items');
    final byPurchase = <String, List<PurchaseLine>>{};
    for (final row in itemRows) {
      byPurchase.putIfAbsent(row['purchaseId'] as String, () => []).add(
            PurchaseLine(
              productId: row['productId'] as String,
              productName: row['productName'] as String,
              quantity: row['quantity'] as int,
              unitCost: (row['unitCost'] as num).toDouble(),
            ),
          );
    }
    return [
      for (final row in rows)
        _purchaseFromMap(row, byPurchase[row['id'] as String] ?? const []),
    ];
  }

  /// بتسجّل فاتورة شراء: مخزون + تكلفة + اللي علينا للمورد، في معاملة واحدة.
  Future<Purchase> createPurchase({
    required String supplierId,
    required List<PurchaseDraftLine> lines,
    required double paidAmount,
    required String paymentMethod,
    String? notes,
  }) async {
    if (lines.isEmpty) {
      throw const ValidationException(message: 'validation.purchase_empty');
    }
    if (paidAmount < 0) {
      throw const ValidationException(
        message: 'validation.purchase_invalid_payment',
      );
    }
    final db = await database.database;
    return db.transaction((txn) async {
      final supplierRows = await txn.query(
        'suppliers',
        where: 'id = ?',
        whereArgs: [supplierId],
        limit: 1,
      );
      if (supplierRows.isEmpty) {
        throw const ValidationException(message: 'validation.supplier_missing');
      }
      final supplier = supplierRows.single;

      final storedLines = <PurchaseLine>[];
      var total = 0.0;
      for (final line in lines) {
        if (line.quantity <= 0) {
          throw const ValidationException(
            message: 'validation.purchase_bad_quantity',
          );
        }
        if (line.unitCost < 0) {
          throw const ValidationException(
            message: 'validation.purchase_bad_cost',
          );
        }
        final productRows = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [line.productId],
          limit: 1,
        );
        if (productRows.isEmpty) {
          throw const ValidationException(
            message: 'validation.product_missing',
          );
        }
        final product = productRows.single;
        // البضاعة تدخل المخزون، وسعر آخر شراء يبقى هو التكلفة.
        await txn.update(
          'products',
          {
            'stockQuantity': (product['stockQuantity'] as int) + line.quantity,
            'buyPrice': line.unitCost,
          },
          where: 'id = ?',
          whereArgs: [line.productId],
        );
        storedLines.add(
          PurchaseLine(
            productId: line.productId,
            productName: product['name'] as String,
            quantity: line.quantity,
            unitCost: line.unitCost,
          ),
        );
        total += line.unitCost * line.quantity;
      }

      total = double.parse(total.toStringAsFixed(2));
      final paid = double.parse(paidAmount.toStringAsFixed(2));
      if (paid > total) {
        throw const ValidationException(
          message: 'validation.purchase_invalid_payment',
        );
      }
      final remaining = double.parse((total - paid).toStringAsFixed(2));
      if (paymentMethod == 'cash' && remaining > 0) {
        throw const ValidationException(
          message: 'validation.purchase_invalid_payment',
        );
      }

      final purchaseId = clock.newId('pur');
      final createdAt = clock.now();
      final purchase = Purchase(
        id: purchaseId,
        purchaseNumber: await _nextPurchaseNumber(txn),
        supplierId: supplierId,
        supplierName: supplier['name'] as String,
        totalAmount: total,
        paidAmount: paid,
        remainingAmount: remaining,
        paymentMethod: paymentMethod,
        createdAt: createdAt,
        lines: storedLines,
        notes: _clean(notes),
      );

      await txn.insert('purchases', {
        'id': purchase.id,
        'purchaseNumber': purchase.purchaseNumber,
        'supplierId': purchase.supplierId,
        'supplierName': purchase.supplierName,
        'totalAmount': purchase.totalAmount,
        'paidAmount': purchase.paidAmount,
        'remainingAmount': purchase.remainingAmount,
        'paymentMethod': purchase.paymentMethod,
        'createdAt': createdAt.toIso8601String(),
        'notes': purchase.notes,
      });
      for (var index = 0; index < storedLines.length; index++) {
        final line = storedLines[index];
        await txn.insert('purchase_items', {
          'id': '$purchaseId-$index',
          'purchaseId': purchaseId,
          'productId': line.productId,
          'productName': line.productName,
          'quantity': line.quantity,
          'unitCost': line.unitCost,
        });
        // البضاعة اللي اتشرت دخلت المخزون.
        await StockMovementRecorder.record(
          txn,
          clock: clock,
          productId: line.productId,
          productName: line.productName,
          quantity: line.quantity,
          reason: 'purchase',
          referenceId: purchaseId,
          referenceNumber: purchase.purchaseNumber,
        );
      }

      // الآجل بيزيد اللي علينا للمورد.
      if (remaining > 0) {
        await txn.rawUpdate(
          'UPDATE suppliers SET totalDebt = totalDebt + ? WHERE id = ?',
          [remaining, supplierId],
        );
      }
      await audit?.record(
        txn,
        action: AuditAction.purchase,
        entity: 'purchase',
        entityId: purchaseId,
        description: 'فاتورة شراء ${purchase.purchaseNumber} من '
            '${purchase.supplierName} بمبلغ '
            '${purchase.totalAmount.toStringAsFixed(2)}',
        amount: purchase.totalAmount,
        reference: purchase.purchaseNumber,
      );
      return purchase;
    });
  }

  /// دفعة للمورد بتقلل اللي علينا.
  Future<Supplier> paySupplier({
    required String supplierId,
    required double amount,
    String? notes,
  }) async {
    final value = double.parse(amount.toStringAsFixed(2));
    if (value <= 0) {
      throw const ValidationException(
        message: 'validation.purchase_invalid_payment',
      );
    }
    final db = await database.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'suppliers',
        where: 'id = ?',
        whereArgs: [supplierId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const ValidationException(message: 'validation.supplier_missing');
      }
      final debt = (rows.single['totalDebt'] as num).toDouble();
      if (value > debt) {
        throw const ValidationException(
          message: 'validation.supplier_payment_too_much',
        );
      }
      await txn.rawUpdate(
        'UPDATE suppliers SET totalDebt = totalDebt - ? WHERE id = ?',
        [value, supplierId],
      );
      final paymentId = clock.newId('spay');
      await txn.insert('supplier_payments', {
        'id': paymentId,
        'supplierId': supplierId,
        'amount': value,
        'date': clock.now().toIso8601String(),
        'notes': _clean(notes),
      });
      await audit?.record(
        txn,
        action: AuditAction.supplierPayment,
        entity: 'supplier',
        entityId: supplierId,
        description: 'سداد للمورد ${rows.single['name']} بمبلغ '
            '${value.toStringAsFixed(2)}',
        amount: value,
        reference: paymentId,
      );
    });
    return (await suppliers()).firstWhere((s) => s.id == supplierId);
  }

  /// كشف حساب المورد: فواتير الشراء والدفعات بترتيب الوقت،
  /// وكل سطر معاه الرصيد اللي علينا بعده.
  Future<SupplierStatement> supplierStatement(String supplierId) async {
    final db = await database.database;
    final supplierRows = await db.query(
      'suppliers',
      where: 'id = ?',
      whereArgs: [supplierId],
      limit: 1,
    );
    if (supplierRows.isEmpty) {
      throw const ValidationException(message: 'validation.supplier_missing');
    }
    final supplier = _supplierFromMap(supplierRows.single);

    final purchaseRows = await db.query(
      'purchases',
      where: 'supplierId = ?',
      whereArgs: [supplierId],
    );
    final paymentRows = await db.query(
      'supplier_payments',
      where: 'supplierId = ?',
      whereArgs: [supplierId],
    );

    final entries = <SupplierStatementEntry>[];
    for (final row in purchaseRows) {
      final total = (row['totalAmount'] as num).toDouble();
      final paid = (row['paidAmount'] as num).toDouble();
      final date = DateTime.parse(row['createdAt'] as String);
      final number = row['purchaseNumber'] as String;
      entries.add(
        SupplierStatementEntry(
          id: '${row['id']}_buy',
          kind: SupplierStatementKind.purchase,
          date: date,
          amount: total,
          balanceAfter: 0,
          reference: number,
        ),
      );
      // الفاتورة الكاش بتتسدد في نفس اللحظة، فبتظهر كدفعة معاها.
      if (paid > 0) {
        entries.add(
          SupplierStatementEntry(
            id: '${row['id']}_paid',
            kind: SupplierStatementKind.payment,
            date: date,
            amount: paid,
            balanceAfter: 0,
            reference: number,
            note: 'purchases.paid_with_invoice',
          ),
        );
      }
    }
    for (final row in paymentRows) {
      entries.add(
        SupplierStatementEntry(
          id: row['id'] as String,
          kind: SupplierStatementKind.payment,
          date: DateTime.parse(row['date'] as String),
          amount: (row['amount'] as num).toDouble(),
          balanceAfter: 0,
          reference: (row['notes'] as String?) ?? '',
        ),
      );
    }

    entries.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      // في نفس اليوم: الفاتورة قبل الدفعة اللي عليها.
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

    // بنحسب الرصيد بعد كل حركة، وبعدين نعرض الأحدث الأول.
    var running = 0.0;
    final withBalance = <SupplierStatementEntry>[];
    for (final entry in entries) {
      running += entry.isPayment ? -entry.amount : entry.amount;
      withBalance.add(
        SupplierStatementEntry(
          id: entry.id,
          kind: entry.kind,
          date: entry.date,
          amount: entry.amount,
          balanceAfter: Money.round(running),
          reference: entry.reference,
          note: entry.note,
        ),
      );
    }

    return SupplierStatement(
      supplierId: supplier.id,
      supplierName: supplier.name,
      phone: supplier.phone,
      totalDebt: supplier.totalDebt,
      entries: withBalance.reversed.toList(),
    );
  }

  /// إجمالي اللي علينا لكل الموردين.
  Future<double> totalSupplierDebt() async {
    final db = await database.database;
    final row = await db.rawQuery(
      'SELECT COALESCE(SUM(totalDebt),0) AS total FROM suppliers',
    );
    return (row.single['total'] as num).toDouble();
  }

  Future<String> _nextPurchaseNumber(Transaction txn) async {
    final row = await txn.rawQuery(
      "SELECT MAX(CAST(SUBSTR(purchaseNumber, 5) AS INTEGER)) AS maxNo "
      "FROM purchases WHERE purchaseNumber LIKE 'PUR-%'",
    );
    final maxNo = (row.single['maxNo'] as int?) ?? 0;
    return 'PUR-${(maxNo + 1).toString().padLeft(4, '0')}';
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Supplier _supplierFromMap(Map<String, Object?> row) => Supplier(
        id: row['id'] as String,
        name: row['name'] as String,
        totalDebt: (row['totalDebt'] as num).toDouble(),
        createdAt: DateTime.parse(row['createdAt'] as String),
        phone: row['phone'] as String?,
        notes: row['notes'] as String?,
      );

  Purchase _purchaseFromMap(
    Map<String, Object?> row,
    List<PurchaseLine> lines,
  ) =>
      Purchase(
        id: row['id'] as String,
        purchaseNumber: row['purchaseNumber'] as String,
        supplierId: row['supplierId'] as String,
        supplierName: row['supplierName'] as String,
        totalAmount: (row['totalAmount'] as num).toDouble(),
        paidAmount: (row['paidAmount'] as num).toDouble(),
        remainingAmount: (row['remainingAmount'] as num).toDouble(),
        paymentMethod: row['paymentMethod'] as String,
        createdAt: DateTime.parse(row['createdAt'] as String),
        lines: lines,
        notes: row['notes'] as String?,
      );
}
