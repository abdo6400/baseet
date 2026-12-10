import 'package:sqflite/sqflite.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/services/shift_tagger.dart';
import 'package:baseet/features/inventory/data/datasources/stock_movement_recorder.dart';

import '../../domain/entities/sales_return.dart';

import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';

/// المرتجعات والإلغاء: بترجّع الكميات للمخزون، وبتظبط مديونية العميل،
/// وبتقفل الفاتورة الأصلية لو رجع كل اللي فيها.
class ReturnsLocalDataSource {
  final AppDatabase database;
  final OperationContext clock;
  ReturnsLocalDataSource(this.database, this.clock, [this.audit]);

  /// اختياري عشان الاختبارات والاستخدام القديم يفضل شغال.
  final AuditRecorder? audit;

  Future<SalesReturn> createReturn({
    required String orderId,
    required Map<String, int> quantitiesByProduct,
    String? reason,
    bool isVoid = false,
  }) async {
    final db = await database.database;
    return db.transaction((txn) async {
      final orders = await txn.query(
        'orders',
        where: 'id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (orders.isEmpty) {
        throw const ValidationException(message: 'validation.order_missing');
      }
      final order = orders.single;
      if ((order['status'] as String?) == 'void') {
        throw const ValidationException(message: 'validation.order_voided');
      }

      final items = await txn.query(
        'order_items',
        where: 'orderId = ?',
        whereArgs: [orderId],
      );
      if (items.isEmpty) {
        throw const ValidationException(message: 'validation.order_empty');
      }

      // الكميات اللي رجعت قبل كده لنفس الفاتورة.
      final returnedRows = await txn.rawQuery(
        'SELECT i.productId AS productId, SUM(i.quantity) AS qty '
        'FROM sales_return_items i '
        'JOIN sales_returns r ON r.id = i.returnId '
        'WHERE r.orderId = ? GROUP BY i.productId',
        [orderId],
      );
      final alreadyReturned = {
        for (final row in returnedRows)
          row['productId'] as String: (row['qty'] as num).toInt(),
      };

      final lines = <SalesReturnLine>[];
      for (final item in items) {
        final productId = item['productId'] as String;
        final sold = item['quantity'] as int;
        final requested = isVoid
            ? sold - (alreadyReturned[productId] ?? 0)
            : (quantitiesByProduct[productId] ?? 0);
        if (requested <= 0) continue;
        final available = sold - (alreadyReturned[productId] ?? 0);
        if (requested > available) {
          throw const ValidationException(
            message: 'validation.return_too_many',
          );
        }
        lines.add(
          SalesReturnLine(
            productId: productId,
            productName: item['productName'] as String,
            quantity: requested,
            unitPrice: (item['customPrice'] as num).toDouble(),
          ),
        );
      }
      if (lines.isEmpty) {
        throw const ValidationException(message: 'validation.return_empty');
      }

      final subtotal = lines.fold<double>(0, (sum, line) => sum + line.total);
      // ضريبة المرتجع بنسبة الفاتورة الأصلية، عشان الفلوس ترجع كاملة.
      final orderTotal = (order['totalAmount'] as num).toDouble();
      final orderTax = ((order['taxAmount'] as num?) ?? 0).toDouble();
      final orderSubtotal = orderTotal - orderTax;
      final taxOnReturn = orderTax <= 0 || orderSubtotal <= 0
          ? 0.0
          : Money.round(orderTax * subtotal / orderSubtotal);
      final total = Money.round(subtotal + taxOnReturn);
      final returnId = clock.newId('ret');
      final createdAt = clock.now();

      final returnNumber = await _nextReturnNumber(txn);
      await txn.insert('sales_returns', {
        'id': returnId,
        'returnNumber': returnNumber,
        'orderId': orderId,
        'invoiceNumber': order['invoiceNumber'],
        'createdAt': createdAt.toIso8601String(),
        'totalAmount': total,
        'taxAmount': taxOnReturn,
        'cashRefund': 0,
        'debtReduction': 0,
        'reason': reason,
        'isVoid': isVoid ? 1 : 0,
      });

      // المرتجع بيتحسب على الوردية المفتوحة، عشان الدرج يطلع صح.
      await tagWithOpenShift(txn, 'sales_returns', returnId);
      await audit?.record(
        txn,
        action: AuditAction.saleReturn,
        entity: 'sales_return',
        entityId: returnId,
        description:
            'مرتجع $returnNumber على فاتورة '
            '${order['invoiceNumber']} بمبلغ ${total.toStringAsFixed(2)}',
        amount: total,
        reference: returnNumber,
      );

      for (final line in lines) {
        await txn.insert('sales_return_items', {
          'id': clock.newId('rti'),
          'returnId': returnId,
          'productId': line.productId,
          'productName': line.productName,
          'quantity': line.quantity,
          'unitPrice': line.unitPrice,
        });
        // البضاعة رجعت للمخزون.
        await txn.rawUpdate(
          'UPDATE products SET stockQuantity = stockQuantity + ? WHERE id = ?',
          [line.quantity, line.productId],
        );
        await StockMovementRecorder.record(
          txn,
          clock: clock,
          productId: line.productId,
          productName: line.productName,
          quantity: line.quantity,
          reason: 'return',
          referenceId: returnId,
          referenceNumber: returnNumber,
        );
      }

      // الفلوس: لو الفاتورة آجلة، جزء من المرتجع بيقلل مديونية العميل.
      final remaining = (order['remainingAmount'] as num).toDouble();
      final customerId = order['customerId'] as String?;
      var debtReduction = 0.0;
      if (customerId != null && remaining > 0) {
        debtReduction = total < remaining ? total : remaining;
        final customers = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [customerId],
          limit: 1,
        );
        if (customers.isNotEmpty) {
          final currentDebt = (customers.single['totalDebt'] as num).toDouble();
          final newDebt = currentDebt - debtReduction;
          await txn.update(
            'customers',
            {'totalDebt': newDebt < 0 ? 0 : newDebt},
            where: 'id = ?',
            whereArgs: [customerId],
          );
          await txn.insert('debt_transactions', {
            'id': clock.newId('txn'),
            'customerId': customerId,
            'type': TransactionType.saleReturn.name,
            'amount': debtReduction,
            'date': createdAt.toIso8601String(),
            'notes': 'مرتجع فاتورة ${order['invoiceNumber']}',
            'remainingBalance': newDebt < 0 ? 0 : newDebt,
          });
        }
      }
      final cashRefund = total - debtReduction;

      await txn.update(
        'sales_returns',
        {'cashRefund': cashRefund, 'debtReduction': debtReduction},
        where: 'id = ?',
        whereArgs: [returnId],
      );

      // الفاتورة الأصلية: المتبقي بيقل، والحالة بتتغير لو رجع كله.
      final newRemaining = remaining - debtReduction;
      final returnedNow = <String, int>{
        for (final line in lines) line.productId: line.quantity,
      };
      var everythingReturned = true;
      for (final item in items) {
        final productId = item['productId'] as String;
        final sold = item['quantity'] as int;
        final totalReturned =
            (alreadyReturned[productId] ?? 0) + (returnedNow[productId] ?? 0);
        if (totalReturned < sold) everythingReturned = false;
      }
      await txn.update(
        'orders',
        {
          'remainingAmount': newRemaining < 0 ? 0 : newRemaining,
          'status': isVoid || everythingReturned ? 'void' : 'partial_return',
        },
        where: 'id = ?',
        whereArgs: [orderId],
      );

      final saved = await txn.query(
        'sales_returns',
        where: 'id = ?',
        whereArgs: [returnId],
      );
      return _fromMap(saved.single, lines);
    });
  }

  Future<String> _nextReturnNumber(Transaction txn) async {
    final row = await txn.rawQuery(
      "SELECT MAX(CAST(SUBSTR(returnNumber, 5) AS INTEGER)) AS maxNo "
      "FROM sales_returns WHERE returnNumber LIKE 'RET-%'",
    );
    final maxNo = (row.single['maxNo'] as int?) ?? 0;
    return 'RET-${(maxNo + 1).toString().padLeft(4, '0')}';
  }

  SalesReturn _fromMap(Map<String, Object?> row, List<SalesReturnLine> lines) =>
      SalesReturn(
        id: row['id'] as String,
        returnNumber: row['returnNumber'] as String,
        orderId: row['orderId'] as String,
        invoiceNumber: row['invoiceNumber'] as String,
        createdAt: DateTime.parse(row['createdAt'] as String),
        lines: lines,
        totalAmount: (row['totalAmount'] as num).toDouble(),
        cashRefund: (row['cashRefund'] as num).toDouble(),
        debtReduction: (row['debtReduction'] as num).toDouble(),
        isVoid: (row['isVoid'] as int) == 1,
        reason: row['reason'] as String?,
      );
}
