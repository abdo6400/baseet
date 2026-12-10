import 'package:sqflite/sqflite.dart';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';

import '../models/shift_model.dart';
import '../../domain/entities/shift.dart';

/// الورديات: وردية واحدة مفتوحة على الجهاز في أي وقت.
///
/// كل فاتورة ومرتجع وسند قبض بيتسجل عليه رقم الوردية، فحساب الوردية بيطلع
/// من المستندات نفسها مش من تقدير.
class ShiftLocalDataSource {
  final AppDatabase database;
  final OperationContext clock;
  final AuditRecorder audit;

  ShiftLocalDataSource(this.database, this.clock, this.audit);

  Future<Shift?> current() async {
    final db = await database.database;
    final rows = await db.query(
      'shifts',
      where: "status = 'open'",
      orderBy: 'openedAt DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ShiftModel.fromMap(rows.single);
  }

  Future<Shift> open({
    required String staffId,
    required String staffName,
    required double openingCash,
  }) async {
    final db = await database.database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        'shifts',
        where: "status = 'open'",
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw const ValidationException(message: 'shift.error_already_open');
      }
      final shift = ShiftModel(
        id: clock.newId('shift'),
        staffId: staffId,
        staffName: staffName,
        openedAt: clock.now(),
        openingCash: Money.round(openingCash),
      );
      await txn.insert('shifts', {
        'id': shift.id,
        'staffId': shift.staffId,
        'staffName': shift.staffName,
        'openedAt': shift.openedAt.toIso8601String(),
        'openingCash': shift.openingCash,
        'status': 'open',
      });
      await audit.record(
        txn,
        action: AuditAction.shiftOpened,
        entity: 'shift',
        entityId: shift.id,
        description:
            'فتح وردية برصيد بداية ${shift.openingCash.toStringAsFixed(2)}',
        amount: shift.openingCash,
        reference: staffName,
      );
      return shift;
    });
  }

  Future<Shift> close({
    required String shiftId,
    required double countedCash,
    required String closedById,
    required String closedByName,
    String? notes,
  }) async {
    final db = await database.database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'shifts',
        where: 'id = ?',
        whereArgs: [shiftId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const ValidationException(message: 'shift.error_missing');
      }
      final shift = ShiftModel.fromMap(rows.single);
      if (!shift.isOpen) {
        throw const ValidationException(message: 'shift.error_closed');
      }
      final totals = await _totalsIn(txn, shift);
      final expected = totals.expectedCash(shift.openingCash);
      final counted = Money.round(countedCash);
      final difference = Money.round(counted - expected);
      final closedAt = clock.now();

      await txn.update(
        'shifts',
        {
          'closedAt': closedAt.toIso8601String(),
          'countedCash': counted,
          'expectedCash': expected,
          'difference': difference,
          'status': 'closed',
          'closedByStaffId': closedById,
          'closedByName': closedByName,
          'notes': notes,
        },
        where: 'id = ?',
        whereArgs: [shiftId],
      );

      await audit.record(
        txn,
        action: AuditAction.shiftClosed,
        entity: 'shift',
        entityId: shiftId,
        description:
            'إقفال وردية ${shift.staffName}: متوقع ${expected.toStringAsFixed(2)} '
            'وجرد ${counted.toStringAsFixed(2)} وفرق ${difference.toStringAsFixed(2)}',
        amount: difference,
        reference: closedByName,
      );

      return ShiftModel(
        id: shift.id,
        staffId: shift.staffId,
        staffName: shift.staffName,
        openedAt: shift.openedAt,
        closedAt: closedAt,
        openingCash: shift.openingCash,
        countedCash: counted,
        expectedCash: expected,
        difference: difference,
        status: ShiftStatus.closed,
        closedByName: closedByName,
        notes: notes,
      );
    });
  }

  Future<List<Shift>> list({int limit = 60}) async {
    final db = await database.database;
    final rows = await db.query(
      'shifts',
      orderBy: 'openedAt DESC',
      limit: limit.clamp(1, 500),
    );
    return rows.map(ShiftModel.fromMap).toList();
  }

  Future<ShiftTotals> totals(String shiftId) async {
    final db = await database.database;
    final rows = await db.query(
      'shifts',
      where: 'id = ?',
      whereArgs: [shiftId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const ValidationException(message: 'shift.error_missing');
    }
    return _totalsIn(db, ShiftModel.fromMap(rows.single));
  }

  Future<ShiftTotals> _totalsIn(DatabaseExecutor db, Shift shift) async {
    double value(List<Map<String, Object?>> rows, String key) =>
        rows.isEmpty || rows.first[key] == null
            ? 0
            : (rows.first[key] as num).toDouble();

    final sales = await db.rawQuery(
      '''
      SELECT COUNT(*) AS invoices,
             COALESCE(SUM(totalAmount), 0) AS total,
             COALESCE(SUM(taxAmount), 0) AS tax,
             COALESCE(SUM(CASE WHEN paymentMethod = 'cash' THEN paidAmount ELSE 0 END), 0) AS cash,
             COALESCE(SUM(CASE WHEN paymentMethod = 'card' THEN paidAmount ELSE 0 END), 0) AS card,
             COALESCE(SUM(CASE WHEN paymentMethod = 'debt' THEN paidAmount ELSE 0 END), 0) AS down,
             COALESCE(SUM(CASE WHEN paymentMethod = 'debt' THEN remainingAmount ELSE 0 END), 0) AS credit
      FROM orders
      WHERE shiftId = ? AND COALESCE(status, '') <> 'void'
    ''',
      [shift.id],
    );

    final returns = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count, COALESCE(SUM(cashRefund), 0) AS refunds
      FROM sales_returns
      WHERE shiftId = ? AND isVoid = 0
    ''',
      [shift.id],
    );

    final collections = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS collected
      FROM debt_transactions
      WHERE shiftId = ? AND type = 'paymentVoucher'
    ''',
      [shift.id],
    );

    return ShiftTotals(
      invoiceCount: value(sales, 'invoices').toInt(),
      returnCount: value(returns, 'count').toInt(),
      salesTotal: Money.round(value(sales, 'total')),
      taxCollected: Money.round(value(sales, 'tax')),
      cashSales: Money.round(value(sales, 'cash')),
      cardSales: Money.round(value(sales, 'card')),
      downPayments: Money.round(value(sales, 'down')),
      creditSales: Money.round(value(sales, 'credit')),
      cashRefunds: Money.round(value(returns, 'refunds')),
      debtCollected: Money.round(value(collections, 'collected')),
    );
  }

  Future<List<ShiftInvoice>> invoices(String shiftId) async {
    final db = await database.database;
    final rows = await db.rawQuery(
      '''
      SELECT o.id, o.invoiceNumber, o.createdAt, o.totalAmount, o.paymentMethod,
             o.customerName,
             (SELECT COUNT(*) FROM order_items i WHERE i.orderId = o.id) AS itemCount,
             (SELECT GROUP_CONCAT(i.productName || ' ×' || i.quantity, '، ')
                FROM order_items i WHERE i.orderId = o.id) AS itemsSummary
      FROM orders o
      WHERE o.shiftId = ? AND COALESCE(o.status, '') <> 'void'
      ORDER BY o.createdAt DESC
    ''',
      [shiftId],
    );
    return rows
        .map(
          (row) => ShiftInvoice(
            id: row['id'] as String,
            number: row['invoiceNumber'] as String,
            at: DateTime.parse(row['createdAt'] as String),
            total: (row['totalAmount'] as num).toDouble(),
            paymentMethod: row['paymentMethod'] as String? ?? 'cash',
            customerName: row['customerName'] as String?,
            itemCount: (row['itemCount'] as num?)?.toInt() ?? 0,
            itemsSummary: row['itemsSummary'] as String? ?? '',
          ),
        )
        .toList();
  }
}
