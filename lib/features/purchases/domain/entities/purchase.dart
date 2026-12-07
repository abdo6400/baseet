/// سطر في فاتورة الشراء: كام حبة من صنف، وبكام للواحدة.
class PurchaseLine {
  const PurchaseLine({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCost,
  });

  final String productId;
  final String productName;
  final int quantity;

  /// سعر الشراء للواحدة — بيبقى تكلفة الصنف بعد كده.
  final double unitCost;

  double get total => unitCost * quantity;
}

/// سطر بندخله وقت إنشاء الفاتورة قبل ما يبقى مستند.
class PurchaseDraftLine {
  const PurchaseDraftLine({
    required this.productId,
    required this.quantity,
    required this.unitCost,
  });

  final String productId;
  final int quantity;
  final double unitCost;
}

/// فاتورة شراء من مورد: بتزود المخزون وبتسجّل اللي علينا.
class Purchase {
  const Purchase({
    required this.id,
    required this.purchaseNumber,
    required this.supplierId,
    required this.supplierName,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.paymentMethod,
    required this.createdAt,
    required this.lines,
    this.notes,
  });

  final String id;
  final String purchaseNumber;
  final String supplierId;
  final String supplierName;
  final double totalAmount;
  final double paidAmount;

  /// اللي فضل علينا للمورد من الفاتورة دي.
  final double remainingAmount;

  /// cash أو debt.
  final String paymentMethod;
  final DateTime createdAt;
  final List<PurchaseLine> lines;
  final String? notes;
}
