/// سطر في المرتجع: كام حبة رجعت من صنف، وبكام.
class SalesReturnLine {
  const SalesReturnLine({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;

  double get total => unitPrice * quantity;
}

/// مستند مرتجع مربوط بفاتورة أصلية.
class SalesReturn {
  const SalesReturn({
    required this.id,
    required this.returnNumber,
    required this.orderId,
    required this.invoiceNumber,
    required this.createdAt,
    required this.lines,
    required this.totalAmount,
    required this.cashRefund,
    required this.debtReduction,
    required this.isVoid,
    this.reason,
  });

  final String id;
  final String returnNumber;
  final String orderId;
  final String invoiceNumber;
  final DateTime createdAt;
  final List<SalesReturnLine> lines;
  final double totalAmount;

  /// اللي اترد كاش للعميل.
  final double cashRefund;

  /// اللي اتخصم من مديونيته.
  final double debtReduction;

  /// إلغاء كامل للفاتورة (كل الكميات رجعت).
  final bool isVoid;
  final String? reason;
}
