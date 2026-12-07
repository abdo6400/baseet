import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/reports/data/models/report_summary_model.dart';
import 'package:baseet/features/reports/domain/entities/report_summary_entity.dart';
import 'package:baseet/features/reports/domain/entities/tax_summary.dart';

abstract class ReportsLocalDataSource {
  Future<ReportSummaryModel> getReportSummary(ReportPeriod period);
  Future<TaxSummary> getTaxSummary(ReportPeriod period);
}

class ReportsLocalDataSourceImpl implements ReportsLocalDataSource {
  final AppDatabase appDatabase;
  final OperationContext context;

  ReportsLocalDataSourceImpl(
      {required AppDatabase database, required this.context})
      : appDatabase = database;

  @override
  Future<TaxSummary> getTaxSummary(ReportPeriod period) async {
    final db = await appDatabase.database;
    final now = context.now();
    final startStr = period.startAt(now).toIso8601String();
    final endStr = period.endBefore(now).toIso8601String();

    // الفواتير: الإجمالي قبل الضريبة والضريبة اللي اتجمعت.
    final sales = await db.rawQuery('''
      SELECT SUM(totalAmount - taxAmount) as taxable, SUM(taxAmount) as tax,
             COUNT(*) as invoices
      FROM orders
      WHERE COALESCE(status, '') <> 'void' AND createdAt >= ? AND createdAt < ?
    ''', [startStr, endStr]);

    // المرتجعات: نفس الحساب بالعكس.
    final returns = await db.rawQuery('''
      SELECT SUM(totalAmount - taxAmount) as taxable, SUM(taxAmount) as tax,
             COUNT(*) as returns
      FROM sales_returns
      WHERE isVoid = 0 AND createdAt >= ? AND createdAt < ?
    ''', [startStr, endStr]);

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
    final salesResult = await db.rawQuery('''
      SELECT SUM(totalAmount) as totalSales, COUNT(*) as invoiceCount
      FROM orders
      WHERE COALESCE(status, '') <> 'void' AND createdAt >= ? AND createdAt < ?
    ''', [startStr, endStr]);

    // 2. Net Profit calculation
    final profitResult = await db.rawQuery('''
      SELECT SUM((order_items.customPrice - order_items.buyPrice) * order_items.quantity) as profit
      FROM order_items
      INNER JOIN orders ON order_items.orderId = orders.id
      WHERE COALESCE(orders.status, '') <> 'void'
        AND orders.createdAt >= ? AND orders.createdAt < ?
    ''', [startStr, endStr]);

    // 3. Cash Sales
    final cashResult = await db.rawQuery('''
      SELECT SUM(totalAmount) as cashSales
      FROM orders
      WHERE paymentMethod = 'cash' AND COALESCE(status, '') <> 'void'
        AND createdAt >= ? AND createdAt < ?
    ''', [startStr, endStr]);

    // 4. Debt Sales
    final debtResult = await db.rawQuery('''
      SELECT SUM(totalAmount) as debtSales
      FROM orders
      WHERE paymentMethod = 'debt' AND COALESCE(status, '') <> 'void'
        AND createdAt >= ? AND createdAt < ?
    ''', [startStr, endStr]);

    // 5. Top Products
    final topResult = await db.rawQuery('''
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
    ''', [startStr, endStr]);

    // 6. المرتجعات: بتقلل المبيعات والربح، والفلوس اللي رجعت للعميل.
    final returnsResult = await db.rawQuery('''
      SELECT SUM(totalAmount) as returnsTotal, SUM(cashRefund) as cashRefunds,
             SUM(debtReduction) as debtReductions
      FROM sales_returns
      WHERE isVoid = 0 AND createdAt >= ? AND createdAt < ?
    ''', [startStr, endStr]);

    // ربح السطور اللي رجعت، بنفس تكلفتها وقت البيع.
    final returnedProfitResult = await db.rawQuery('''
      SELECT SUM((ri.unitPrice - oi.buyPrice) * ri.quantity) as profit
      FROM sales_return_items ri
      INNER JOIN sales_returns r ON r.id = ri.returnId
      INNER JOIN order_items oi
        ON oi.orderId = r.orderId AND oi.productId = ri.productId
      INNER JOIN orders o ON o.id = r.orderId
      WHERE r.isVoid = 0 AND COALESCE(o.status, '') <> 'void'
        AND r.createdAt >= ? AND r.createdAt < ?
    ''', [startStr, endStr]);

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
}
