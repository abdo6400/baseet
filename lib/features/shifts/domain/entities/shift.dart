import 'package:equatable/equatable.dart';

import 'package:baseet/core/utils/money.dart';

enum ShiftStatus { open, closed }

/// وردية كاشير: بتفتح برصيد نقدي في الدرج، وبتتقفل بجرد فعلي.
/// الفرق بين المتوقع والجرد بيتسجل، وده أهم رقم في إقفال الوردية.
class Shift extends Equatable {
  final String id;
  final String staffId;
  final String staffName;
  final DateTime openedAt;
  final DateTime? closedAt;
  final double openingCash;
  final double? countedCash;
  final double? expectedCash;
  final double? difference;
  final ShiftStatus status;
  final String? closedByName;
  final String? notes;

  const Shift({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.openedAt,
    this.closedAt,
    this.openingCash = 0,
    this.countedCash,
    this.expectedCash,
    this.difference,
    this.status = ShiftStatus.open,
    this.closedByName,
    this.notes,
  });

  bool get isOpen => status == ShiftStatus.open;

  Duration get length => (closedAt ?? DateTime.now()).difference(openedAt);

  @override
  List<Object?> get props => [
        id,
        staffId,
        staffName,
        openedAt,
        closedAt,
        openingCash,
        countedCash,
        expectedCash,
        difference,
        status,
        closedByName,
        notes,
      ];
}

/// حساب الوردية: كل حركة نقدية ليها سطر هنا، ومنهم بيتحسب المتوقع في الدرج.
class ShiftTotals extends Equatable {
  final int invoiceCount;
  final int returnCount;
  final double salesTotal;
  final double cashSales;
  final double cardSales;
  final double creditSales;
  final double downPayments;
  final double cashRefunds;
  final double debtCollected;
  final double taxCollected;

  const ShiftTotals({
    this.invoiceCount = 0,
    this.returnCount = 0,
    this.salesTotal = 0,
    this.cashSales = 0,
    this.cardSales = 0,
    this.creditSales = 0,
    this.downPayments = 0,
    this.cashRefunds = 0,
    this.debtCollected = 0,
    this.taxCollected = 0,
  });

  /// النقد اللي دخل الدرج فعلاً من غير رصيد البداية.
  double get cashIn => Money.round(cashSales + downPayments + debtCollected);

  /// النقد اللي خرج من الدرج.
  double get cashOut => Money.round(cashRefunds);

  /// المتوقع في الدرج = رصيد البداية + الداخل - الخارج.
  double expectedCash(double openingCash) =>
      Money.round(openingCash + cashIn - cashOut);

  static const empty = ShiftTotals();

  @override
  List<Object?> get props => [
        invoiceCount,
        returnCount,
        salesTotal,
        cashSales,
        cardSales,
        creditSales,
        downPayments,
        cashRefunds,
        debtCollected,
        taxCollected,
      ];
}

/// فاتورة جوه وردية: بتظهر في تفاصيل الوردية عشان تعرف الوردية باعت إيه.
class ShiftInvoice extends Equatable {
  final String id;
  final String number;
  final DateTime at;
  final double total;
  final String paymentMethod;
  final String? customerName;
  final int itemCount;
  final String itemsSummary;

  const ShiftInvoice({
    required this.id,
    required this.number,
    required this.at,
    required this.total,
    required this.paymentMethod,
    this.customerName,
    this.itemCount = 0,
    this.itemsSummary = '',
  });

  @override
  List<Object?> get props => [
        id,
        number,
        at,
        total,
        paymentMethod,
        customerName,
        itemCount,
        itemsSummary,
      ];
}

/// صف في تقرير آخر اليوم: وردية واحدة بكل أرقامها.
class ShiftDayRow extends Equatable {
  final Shift shift;
  final ShiftTotals totals;

  const ShiftDayRow({required this.shift, required this.totals});

  @override
  List<Object?> get props => [shift, totals];
}
