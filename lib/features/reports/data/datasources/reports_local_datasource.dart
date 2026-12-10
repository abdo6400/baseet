import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/reports/data/models/report_summary_model.dart';
import 'package:baseet/features/reports/domain/entities/report_summary_entity.dart';
import 'package:baseet/features/reports/domain/entities/tax_summary.dart';
import 'package:baseet/features/reports/domain/entities/end_of_day_report.dart';
import 'package:baseet/features/shifts/data/datasources/shift_local_datasource.dart';
import 'package:baseet/features/shifts/domain/entities/shift.dart';
import 'package:baseet/features/shifts/data/models/shift_model.dart';

abstract class ReportsLocalDataSource {
  Future<ReportSummaryModel> getReportSummary(ReportPeriod period);
  Future<TaxSummary> getTaxSummary(ReportPeriod period);
  Future<EndOfDayReport> endOfDay(DateTime day);
}

class ReportsLocalDataSourceImpl implements ReportsLocalDataSource {
  final AppDatabase appDatabase;
  final OperationContext context;
  final ShiftLocalDataSource shifts;

  ReportsLocalDataSourceImpl({
    required AppDatabase database,
    required this.context,
    required this.shifts,
  }) : appDatabase = database;

  @override
  Future<TaxSummary> getTaxSummary(ReportPeriod period) async {
    final db = await appDatabase.database;
    final now = context.now();
    final startStr = period.startAt(now).toIso8601String();
    final endStr = period.endBefore(now).toIso8601String();

    // الفواتير: الإجمالي قبل الضريبة والضريبة اللي اتجمعت.
    final sales = await db.rawQuery(
      '''
      SELECT SUM(totalAmount - taxAmount) as taxable, SUM(taxAmount) as tax,
             COUNT(*) as invoices
      FROM orders
      WHERE COALESCE(status, '') <> 'void' AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    // المرتجعات: نفس الحساب بالعكس.
    final returns = await db.rawQuery(
      '''
      SELECT SUM(totalAmount - taxAmount) as taxable, SUM(taxAmount) as tax,
             COUNT(*) as returns
      FROM sales_returns
      WHERE isVoid = 0 AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    double value(List<Map<String, Object?>> rows, String key) =>
        rows.isNotEmpty && rows.first[key] != null
            ? (rows.first[key] as num).toDouble()
            : 0;

    return TaxSummary(
      // بالقرش، عشان الجمع في SQLite بيرجّع كسور عشرية.
      taxableSales: Money.round(value(sales, 'taxable')),
      taxCollected: Money.round(value(sales, 'tax')),
      returnsTaxable: Money.round(value(returns, 'taxable')),
      taxOnReturns: Money.round(value(returns, 'tax')),
      invoicesCount: value(sales, 'invoices').toInt(),
      returnsCount: value(returns, 'returns').toInt(),
    );
  }

  @override
  Future<ReportSummaryModel> getReportSummary(ReportPeriod period) async {
    final db = await appDatabase.database;
    final now = context.now();
    final startStr = period.startAt(now).toIso8601String();
    final endStr = period.endBefore(now).toIso8601String();

    // 1. Total Sales & Invoices Count
    final salesResult = await db.rawQuery(
      '''
      SELECT SUM(totalAmount) as totalSales, COUNT(*) as invoiceCount
      FROM orders
      WHERE COALESCE(status, '') <> 'void' AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    // 2. Net Profit calculation
    final profitResult = await db.rawQuery(
      '''
      SELECT SUM((order_items.customPrice - order_items.buyPrice) * order_items.quantity) as profit
      FROM order_items
      INNER JOIN orders ON order_items.orderId = orders.id
      WHERE COALESCE(orders.status, '') <> 'void'
        AND orders.createdAt >= ? AND orders.createdAt < ?
    ''',
      [startStr, endStr],
    );

    // 3. Cash Sales
    final cashResult = await db.rawQuery(
      '''
      SELECT SUM(totalAmount) as cashSales
      FROM orders
      WHERE paymentMethod = 'cash' AND COALESCE(status, '') <> 'void'
        AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    // 4. Debt Sales
    final debtResult = await db.rawQuery(
      '''
      SELECT SUM(totalAmount) as debtSales
      FROM orders
      WHERE paymentMethod = 'debt' AND COALESCE(status, '') <> 'void'
        AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    // 5. Top Products
    final topResult = await db.rawQuery(
      '''
      SELECT 
        order_items.productName as productName,
        SUM(order_items.quantity) as soldQuantity,
        SUM(order_items.customPrice * order_items.quantity) as totalRevenue
      FROM order_items
      INNER JOIN orders ON order_items.orderId = orders.id
      WHERE COALESCE(orders.status, '') <> 'void'
        AND orders.createdAt >= ? AND orders.createdAt < ?
      GROUP BY order_items.productName
      ORDER BY soldQuantity DESC
      LIMIT 6
    ''',
      [startStr, endStr],
    );

    // 6. المرتجعات: بتقلل المبيعات والربح، والفلوس اللي رجعت للعميل.
    final returnsResult = await db.rawQuery(
      '''
      SELECT SUM(totalAmount) as returnsTotal, SUM(cashRefund) as cashRefunds,
             SUM(debtReduction) as debtReductions
      FROM sales_returns
      WHERE isVoid = 0 AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    // ربح السطور اللي رجعت، بنفس تكلفتها وقت البيع.
    final returnedProfitResult = await db.rawQuery(
      '''
      SELECT SUM((ri.unitPrice - oi.buyPrice) * ri.quantity) as profit
      FROM sales_return_items ri
      INNER JOIN sales_returns r ON r.id = ri.returnId
      INNER JOIN order_items oi
        ON oi.orderId = r.orderId AND oi.productId = ri.productId
      INNER JOIN orders o ON o.id = r.orderId
      WHERE r.isVoid = 0 AND COALESCE(o.status, '') <> 'void'
        AND r.createdAt >= ? AND r.createdAt < ?
    ''',
      [startStr, endStr],
    );

    final double totalSales =
        (salesResult.isNotEmpty && salesResult.first['totalSales'] != null)
            ? (salesResult.first['totalSales'] as num).toDouble()
            : 0;

    final int invoiceCount =
        (salesResult.isNotEmpty && salesResult.first['invoiceCount'] != null)
            ? (salesResult.first['invoiceCount'] as int)
            : 0;

    double sumOf(List<Map<String, Object?>> rows, String key) =>
        rows.isNotEmpty && rows.first[key] != null
            ? (rows.first[key] as num).toDouble()
            : 0;

    final double returnsTotal = sumOf(returnsResult, 'returnsTotal');
    final double cashRefunds = sumOf(returnsResult, 'cashRefunds');
    final double debtReductions = sumOf(returnsResult, 'debtReductions');
    final double netProfit =
        sumOf(profitResult, 'profit') - sumOf(returnedProfitResult, 'profit');

    final double cashSales = sumOf(cashResult, 'cashSales') - cashRefunds;

    final double debtSales = sumOf(debtResult, 'debtSales') - debtReductions;

    List<TopProductStat> topProducts = topResult.map((m) {
      return TopProductStatModel.fromMap(m);
    }).toList();

    return ReportSummaryModel(
      totalSales: totalSales,
      returnsTotal: returnsTotal,
      netProfit: netProfit,
      cashSales: cashSales,
      debtSales: debtSales,
      totalInvoicesCount: invoiceCount,
      topProducts: topProducts,
    );
  }

  /// تقرير آخر اليوم: بيقرأ اليوم كله من المستندات نفسها، والورديات
  /// بتتحسب بأرقامها هي (نفس حساب شاشة الوردية) عشان الرقمين يتطابقوا.
  @override
  Future<EndOfDayReport> endOfDay(DateTime day) async {
    final db = await appDatabase.database;
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final startStr = start.toIso8601String();
    final endStr = end.toIso8601String();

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
      WHERE COALESCE(status, '') <> 'void' AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    final returns = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count, COALESCE(SUM(totalAmount), 0) AS total,
             COALESCE(SUM(cashRefund), 0) AS cash
      FROM sales_returns
      WHERE isVoid = 0 AND createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    final profit = await db.rawQuery(
      '''
      SELECT COALESCE(SUM((i.customPrice - i.buyPrice) * i.quantity), 0) AS profit
      FROM order_items i
      INNER JOIN orders o ON o.id = i.orderId
      WHERE COALESCE(o.status, '') <> 'void'
        AND o.createdAt >= ? AND o.createdAt < ?
    ''',
      [startStr, endStr],
    );

    final returnedProfit = await db.rawQuery(
      '''
      SELECT COALESCE(SUM((ri.unitPrice - oi.buyPrice) * ri.quantity), 0) AS profit
      FROM sales_return_items ri
      INNER JOIN sales_returns r ON r.id = ri.returnId
      INNER JOIN order_items oi ON oi.orderId = r.orderId AND oi.productId = ri.productId
      WHERE r.isVoid = 0 AND r.createdAt >= ? AND r.createdAt < ?
    ''',
      [startStr, endStr],
    );

    final collections = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS collected
      FROM debt_transactions
      WHERE type = 'paymentVoucher' AND date >= ? AND date < ?
    ''',
      [startStr, endStr],
    );

    final purchases = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(totalAmount), 0) AS total, COALESCE(SUM(paidAmount), 0) AS paid
      FROM purchases
      WHERE createdAt >= ? AND createdAt < ?
    ''',
      [startStr, endStr],
    );

    final supplierPayments = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS paid
      FROM supplier_payments
      WHERE date >= ? AND date < ?
    ''',
      [startStr, endStr],
    );

    final debts = await db.rawQuery(
      'SELECT COALESCE(SUM(totalDebt), 0) AS total FROM customers',
    );

    final shiftRows = await db.query(
      'shifts',
      where: 'openedAt < ? AND (closedAt IS NULL OR closedAt >= ?)',
      whereArgs: [endStr, startStr],
      orderBy: 'openedAt',
    );
    final shiftRowsOut = <ShiftDayRow>[];
    for (final row in shiftRows) {
      final shift = ShiftModel.fromMap(row);
      final totals = await shifts.totals(shift.id);
      shiftRowsOut.add(ShiftDayRow(shift: shift, totals: totals));
    }

    final staffRows = await db.rawQuery(
      '''
      SELECT COALESCE(staffId, '') AS staffId,
             COALESCE(staffName, '—') AS staffName,
             COUNT(*) AS invoices,
             COALESCE(SUM(totalAmount), 0) AS total
      FROM orders
      WHERE COALESCE(status, '') <> 'void' AND createdAt >= ? AND createdAt < ?
      GROUP BY staffId, staffName
      ORDER BY total DESC
    ''',
      [startStr, endStr],
    );

    final topRows = await db.rawQuery(
      '''
      SELECT i.productName AS productName,
             SUM(i.quantity) AS soldQuantity,
             SUM(i.customPrice * i.quantity) AS totalRevenue
      FROM order_items i
      INNER JOIN orders o ON o.id = i.orderId
      WHERE COALESCE(o.status, '') <> 'void'
        AND o.createdAt >= ? AND o.createdAt < ?
      GROUP BY i.productName
      ORDER BY soldQuantity DESC
      LIMIT 8
    ''',
      [startStr, endStr],
    );

    final lowStockRows = await db.rawQuery('''
      SELECT name, stockQuantity, minStockLimit
      FROM products
      WHERE stockQuantity <= minStockLimit
      ORDER BY stockQuantity
      LIMIT 20
    ''');

    return EndOfDayReport(
      day: start,
      invoiceCount: value(sales, 'invoices').toInt(),
      returnCount: value(returns, 'count').toInt(),
      salesTotal: Money.round(value(sales, 'total')),
      taxCollected: Money.round(value(sales, 'tax')),
      cashSales: Money.round(value(sales, 'cash')),
      cardSales: Money.round(value(sales, 'card')),
      downPayments: Money.round(value(sales, 'down')),
      creditSales: Money.round(value(sales, 'credit')),
      returnsTotal: Money.round(value(returns, 'total')),
      cashRefunds: Money.round(value(returns, 'cash')),
      netProfit: Money.round(
        value(profit, 'profit') - value(returnedProfit, 'profit'),
      ),
      debtCollected: Money.round(value(collections, 'collected')),
      purchasesTotal: Money.round(value(purchases, 'total')),
      supplierPayments: Money.round(value(supplierPayments, 'paid')),
      totalDebt: Money.round(value(debts, 'total')),
      shifts: shiftRowsOut,
      staff: staffRows
          .map(
            (row) => StaffDayRow(
              staffId: row['staffId'] as String? ?? '',
              staffName: row['staffName'] as String? ?? '—',
              invoiceCount: (row['invoices'] as num?)?.toInt() ?? 0,
              salesTotal: Money.round((row['total'] as num?)?.toDouble() ?? 0),
            ),
          )
          .toList(),
      topProducts: topRows.map(TopProductStatModel.fromMap).toList(),
      lowStock: lowStockRows
          .map(
            (row) => LowStockItem(
              productName: row['name'] as String,
              quantity: (row['stockQuantity'] as num).toInt(),
              minQuantity: (row['minStockLimit'] as num).toInt(),
            ),
          )
          .toList(),
    );
  }
}
