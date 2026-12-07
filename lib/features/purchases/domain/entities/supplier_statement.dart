/// نوع حركة في كشف المورد: فاتورة شراء (بتزود اللي علينا) أو دفعة (بتقلله).
enum SupplierStatementKind { purchase, payment }

/// سطر واحد في كشف حساب المورد، بالرصيد اللي بعده.
class SupplierStatementEntry {
  const SupplierStatementEntry({
    required this.id,
    required this.kind,
    required this.date,
    required this.amount,
    required this.balanceAfter,
    this.reference = '',
    this.note,
  });

  final String id;
  final SupplierStatementKind kind;
  final DateTime date;

  /// دايمًا بالموجب؛ النوع هو اللي بيحدد زيادة ولا نقص.
  final double amount;

  /// اللي علينا للمورد بعد الحركة دي.
  final double balanceAfter;

  /// رقم فاتورة الشراء، أو ملاحظة الدفعة.
  final String reference;
  final String? note;

  bool get isPayment => kind == SupplierStatementKind.payment;
}

/// كشف حساب مورد كامل: الحركات والرصيد الحالي.
class SupplierStatement {
  const SupplierStatement({
    required this.supplierId,
    required this.supplierName,
    this.phone,
    this.totalDebt = 0,
    this.entries = const [],
  });

  final String supplierId;
  final String supplierName;
  final String? phone;
  final double totalDebt;

  /// الأحدث الأول، وكل سطر معاه رصيده.
  final List<SupplierStatementEntry> entries;

  double get totalPurchases => entries
      .where((entry) => !entry.isPayment)
      .fold<double>(0, (sum, entry) => sum + entry.amount);

  double get totalPayments => entries
      .where((entry) => entry.isPayment)
      .fold<double>(0, (sum, entry) => sum + entry.amount);
}
