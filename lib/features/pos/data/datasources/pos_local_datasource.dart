import 'package:baseet/features/debt_ledger/domain/entities/debt_policy.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:sqflite/sqflite.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/pos/data/models/order_model.dart';
import 'package:baseet/features/catalog/data/models/product_model.dart';
import 'package:baseet/features/inventory/data/datasources/stock_movement_recorder.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';

abstract class PosLocalDataSource {
  Future<List<ProductModel>> getCatalog({
    String? categoryId,
    String? searchQuery,
  });
  Future<OrderModel> checkout(OrderModel order);
  Future<double> getTodaySalesTotal();
}

class PosLocalDataSourceImpl implements PosLocalDataSource {
  final AppDatabase appDatabase;
  final OperationContext context;
  final AuditRecorder audit;

  PosLocalDataSourceImpl({
    required AppDatabase database,
    required this.context,
    required this.audit,
  }) : appDatabase = database;

  @override
  Future<List<ProductModel>> getCatalog({
    String? categoryId,
    String? searchQuery,
  }) async {
    final db = await appDatabase.database;

    String whereClause = '';
    final List<dynamic> whereArgs = [];

    if (categoryId != null && categoryId != 'cat_0' && categoryId.isNotEmpty) {
      whereClause = 'categoryId = ?';
      whereArgs.add(categoryId);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim()}%';
      final searchCondition =
          '(name LIKE ? OR barcode LIKE ? OR categoryName LIKE ?)';
      whereClause = whereClause.isEmpty
          ? searchCondition
          : '$whereClause AND $searchCondition';
      whereArgs.addAll([q, q, q]);
    }

    final maps = await db.query(
      'products',
      where: whereClause.isEmpty ? null : whereClause,
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'name ASC',
    );

    return maps.map((map) => ProductModel.fromMap(map)).toList();
  }

  @override
  Future<OrderModel> checkout(OrderModel order) async {
    final db = await appDatabase.database;
    var invoiceNumber = order.invoiceNumber;

    await db.transaction((txn) async {
      // البيع لازم يكون جوه وردية مفتوحة: الوردية هي اللي بيتقفل عليها
      // الدرج، ففاتورة من غير وردية معناها فلوس من غير مسؤول.
      final shiftRows = await txn.query(
        'shifts',
        columns: ['id', 'status'],
        where: 'id = ?',
        whereArgs: [order.shiftId],
        limit: 1,
      );
      if (shiftRows.isEmpty || shiftRows.single['status'] != 'open') {
        throw const ValidationException(message: 'validation.shift_closed');
      }

      // رقم الفاتورة متسلسل (INV-0001, INV-0002...) وبيتحسب جوه نفس
      // المعاملة عشان مفيش فاتورتين ياخدوا نفس الرقم.
      invoiceNumber = await _nextInvoiceNumber(txn);
      final orderMap = Map<String, Object?>.from(order.toMap())
        ..['invoiceNumber'] = invoiceNumber;

      // 1. Insert Order
      await txn.insert(
        'orders',
        orderMap,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      // 2. Insert Order Items & Update Product Stock
      for (final item in order.items) {
        await txn.insert(
            'order_items',
            {
              'id': '${order.id}_${item.product.id}',
              'orderId': order.id,
              'productId': item.product.id,
              'productName': item.product.name,
              'categoryName': item.product.categoryName,
              'buyPrice': item.product.buyPrice,
              'sellPrice': item.product.sellPrice,
              'quantity': item.quantity,
              'customPrice': item.customPrice,
            },
            conflictAlgorithm: ConflictAlgorithm.abort);

        final updated = await txn.rawUpdate(
          '''
          UPDATE products SET stockQuantity = stockQuantity - ?
          WHERE id = ? AND stockQuantity >= ?
        ''',
          [item.quantity, item.product.id, item.quantity],
        );
        if (updated != 1) {
          throw const ValidationException(
            message: 'validation.insufficient_stock',
          );
        }
        // البيع بيطلّع بضاعة من المخزون.
        await StockMovementRecorder.record(
          txn,
          clock: context,
          productId: item.product.id,
          productName: item.product.name,
          quantity: -item.quantity,
          reason: 'sale',
          referenceId: order.id,
          referenceNumber: invoiceNumber,
        );
      }

      // 2.1 سجل التدقيق: كل فاتورة بتتسجل بمين باعها وبكام، وأي تعديل
      // سعر في السلة بيتسجل لوحده عشان يبان في المراجعة.
      final overridden = order.items.where(
        (item) => (item.customPrice - item.product.sellPrice).abs() >= 0.005,
      );
      await audit.record(
        txn,
        action: AuditAction.sale,
        entity: 'order',
        entityId: order.id,
        description:
            'فاتورة بيع $invoiceNumber بمبلغ ${order.totalAmount.toStringAsFixed(2)} '
            '(${_methodLabel(order.paymentMethod)})',
        amount: order.totalAmount,
        reference: invoiceNumber,
      );
      if (overridden.isNotEmpty) {
        await audit.record(
          txn,
          action: AuditAction.priceOverridden,
          entity: 'order',
          entityId: order.id,
          description:
              'تعديل سعر في $invoiceNumber: ${overridden.map((item) => '${item.product.name} '
                  '${item.product.sellPrice.toStringAsFixed(2)} ← '
                  '${item.customPrice.toStringAsFixed(2)}').join('، ')}',
          reference: invoiceNumber,
        );
      }

      // 3. Update Customer Debt if paymentMethod == debt
      if (order.paymentMethod == PaymentMethod.debt &&
          order.customerId != null) {
        final custMaps = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [order.customerId],
          limit: 1,
        );

        if (custMaps.isEmpty) {
          throw const ValidationException(
            message: 'validation.customer_missing',
          );
        }
        {
          final currentDebt = (custMaps.first['totalDebt'] as num).toDouble();
          final newDebt = DebtPolicy.addCredit(
            currentDebt,
            order.remainingAmount,
            (custMaps.first['creditLimit'] as num).toDouble(),
          ).fold(
            (failure) => throw ValidationException(message: failure.message),
            (balance) => balance,
          );

          await txn.update(
            'customers',
            {'totalDebt': newDebt, 'status': custMaps.first['status']},
            where: 'id = ?',
            whereArgs: [order.customerId],
          );

          await txn.insert('debt_transactions', {
            'id': context.newId('tx'),
            'customerId': order.customerId!,
            'type': TransactionType.saleCredit.name,
            'amount': order.remainingAmount,
            'date': context.now().toIso8601String(),
            'notes': 'فاتورة مبيعات آجل $invoiceNumber',
            'remainingBalance': newDebt,
          });
        }
      }
    });

    return OrderModel(
      id: order.id,
      invoiceNumber: invoiceNumber,
      shiftId: order.shiftId,
      staffId: order.staffId,
      staffName: order.staffName,
      items: order.items,
      totalAmount: order.totalAmount,
      taxAmount: order.taxAmount,
      taxRate: order.taxRate,
      paidAmount: order.paidAmount,
      remainingAmount: order.remainingAmount,
      paymentMethod: order.paymentMethod,
      customerId: order.customerId,
      customerName: order.customerName,
      createdAt: order.createdAt,
      notes: order.notes,
      receiptPath: order.receiptPath,
    );
  }

  /// اسم طريقة الدفع بالعربي لسطر سجل التدقيق.
  String _methodLabel(PaymentMethod method) => switch (method) {
        PaymentMethod.cash => 'نقدي',
        PaymentMethod.card => 'بطاقة',
        PaymentMethod.debt => 'آجل',
      };

  /// آخر رقم فاتورة + 1. بيقرأ من الأرقام الموجودة نفسها، فمفيش عدّاد يضيع.
  Future<String> _nextInvoiceNumber(DatabaseExecutor txn) async {
    final rows = await txn.rawQuery(
      "SELECT MAX(CAST(SUBSTR(invoiceNumber, 5) AS INTEGER)) AS maxNo "
      "FROM orders WHERE invoiceNumber LIKE 'INV-%'",
    );
    final maxNo = (rows.first['maxNo'] as num?)?.toInt() ?? 0;
    return 'INV-${(maxNo + 1).toString().padLeft(4, '0')}';
  }

  @override
  Future<double> getTodaySalesTotal() async {
    final db = await appDatabase.database;
    final now = context.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
    final endOfDay = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).toIso8601String();

    final result = await db.rawQuery(
      '''
      SELECT SUM(totalAmount) as totalSales
      FROM orders
      WHERE createdAt >= ? AND createdAt < ?
    ''',
      [startOfDay, endOfDay],
    );

    if (result.isNotEmpty && result.first['totalSales'] != null) {
      return (result.first['totalSales'] as num).toDouble();
    }
    return 0.0;
  }
}
