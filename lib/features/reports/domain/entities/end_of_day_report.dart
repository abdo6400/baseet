import 'package:equatable/equatable.dart';

import 'package:baseet/features/shifts/domain/entities/shift.dart';

import 'report_summary_entity.dart';

/// مين باع إيه في اليوم: صف لكل موظف.
class StaffDayRow extends Equatable {
  final String staffId;
  final String staffName;
  final int invoiceCount;
  final double salesTotal;

  const StaffDayRow({
    required this.staffId,
    required this.staffName,
    required this.invoiceCount,
    required this.salesTotal,
  });

  @override
  List<Object?> get props => [staffId, staffName, invoiceCount, salesTotal];
}

class LowStockItem extends Equatable {
  final String productName;
  final int quantity;
  final int minQuantity;

  const LowStockItem({
    required this.productName,
    required this.quantity,
    required this.minQuantity,
  });

  @override
  List<Object?> get props => [productName, quantity, minQuantity];
}

/// تقرير آخر اليوم: كل اللي حصل في يوم واحد في شاشة واحدة.
///
/// الأرقام كلها من المستندات نفسها (فواتير، مرتجعات، سندات، مشتريات)،
/// والورديات بجردها وفرقها، عشان صاحب المحل يقفل اليوم وهو متأكد.
class EndOfDayReport extends Equatable {
  final DateTime day;
  final int invoiceCount;
  final int returnCount;
  final double salesTotal;
  final double cashSales;
  final double cardSales;
  final double creditSales;
  final double downPayments;
  final double returnsTotal;
  final double cashRefunds;
  final double taxCollected;
  final double netProfit;
  final double debtCollected;
  final double purchasesTotal;
  final double supplierPayments;
  final double totalDebt;
  final List<ShiftDayRow> shifts;
  final List<StaffDayRow> staff;
  final List<TopProductStat> topProducts;
  final List<LowStockItem> lowStock;

  const EndOfDayReport({
    required this.day,
    this.invoiceCount = 0,
    this.returnCount = 0,
    this.salesTotal = 0,
    this.cashSales = 0,
    this.cardSales = 0,
    this.creditSales = 0,
    this.downPayments = 0,
    this.returnsTotal = 0,
    this.cashRefunds = 0,
    this.taxCollected = 0,
    this.netProfit = 0,
    this.debtCollected = 0,
    this.purchasesTotal = 0,
    this.supplierPayments = 0,
    this.totalDebt = 0,
    this.shifts = const [],
    this.staff = const [],
    this.topProducts = const [],
    this.lowStock = const [],
  });

  double get netSales => salesTotal - returnsTotal;

  /// النقد اللي المفروض يكون في الدرج من حركة اليوم (من غير رصيد بداية الوردية).
  double get cashMovement =>
      cashSales + downPayments + debtCollected - cashRefunds;

  double get averageInvoice =>
      invoiceCount == 0 ? 0 : salesTotal / invoiceCount;

  @override
  List<Object?> get props => [
        day,
        invoiceCount,
        returnCount,
        salesTotal,
        cashSales,
        cardSales,
        creditSales,
        downPayments,
        returnsTotal,
        cashRefunds,
        taxCollected,
        netProfit,
        debtCollected,
        purchasesTotal,
        supplierPayments,
        totalDebt,
        shifts,
        staff,
        topProducts,
        lowStock,
      ];
}
