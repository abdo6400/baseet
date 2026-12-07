import 'package:baseet/core/utils/money.dart';

/// ملخص الضريبة في فترة: المحصل على الفواتير ناقص ضريبة المرتجعات.
class TaxSummary {
  const TaxSummary({
    this.taxableSales = 0,
    this.taxCollected = 0,
    this.returnsTaxable = 0,
    this.taxOnReturns = 0,
    this.invoicesCount = 0,
    this.returnsCount = 0,
  });

  /// مبيعات قبل الضريبة، والضريبة اللي اتجمعت عليها.
  final double taxableSales;
  final double taxCollected;

  /// مرتجعات قبل الضريبة، والضريبة اللي رجعت معاها.
  final double returnsTaxable;
  final double taxOnReturns;

  final int invoicesCount;
  final int returnsCount;

  double get netSales => Money.round(taxableSales - returnsTaxable);
  double get netTax => Money.round(taxCollected - taxOnReturns);
  bool get isEmpty => invoicesCount == 0 && returnsCount == 0;
}
