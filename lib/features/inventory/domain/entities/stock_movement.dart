/// حركة مخزون واحدة: كام حبة دخلت أو خرجت، والرصيد بقى كام بعدها.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.balanceAfter,
    required this.reason,
    required this.referenceId,
    required this.referenceNumber,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String productId;
  final String productName;

  /// بالموجب لو دخل، بالسالب لو خرج.
  final int quantity;

  /// رصيد الصنف بعد الحركة — عشان السجل يطابق المخزون.
  final int balanceAfter;

  /// sale / return / purchase.
  final String reason;

  /// المستند اللي الحركة جاية منه (فاتورة بيع، مرتجع، فاتورة شراء).
  final String referenceId;
  final String referenceNumber;
  final DateTime createdAt;
  final String? note;

  bool get isIn => quantity > 0;
}
