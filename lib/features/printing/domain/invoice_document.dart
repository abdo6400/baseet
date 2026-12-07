import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/business/domain/entities/business_data.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';

/// صنف واحد في الفاتورة، بأرقام جاهزة للعرض.
class InvoiceLine {
  const InvoiceLine({
    this.productId = '',
    required this.name,
    required this.quantity,
    required this.price,
    required this.total,
  });

  final String productId;
  final String name;
  final int quantity;
  final double price;
  final double total;
}

/// كل اللي بيظهر في الفاتورة، سواء اطبعناها PDF أو على طابعة حرارية.
/// الاتنين بيقروا من نفس النموذج، فالشكل والبيانات متطابقين.
class InvoiceDocument {
  const InvoiceDocument({
    required this.storeName,
    required this.storePhone,
    required this.storeAddress,
    required this.invoiceNumber,
    required this.createdAt,
    required this.customerName,
    required this.paymentLabel,
    required this.lines,
    this.subtotal,
    this.taxAmount = 0,
    this.taxRate = 0,
    required this.total,
    required this.paid,
    required this.remaining,
  });

  final String storeName;
  final String storePhone;
  final String storeAddress;
  final String invoiceNumber;
  final DateTime createdAt;
  final String customerName;
  final String paymentLabel;
  final List<InvoiceLine> lines;

  /// قيمة الضريبة ونسبتها (صفر لو مش متفعلة)، والإجمالي قبلها.
  final double taxAmount;
  final double taxRate;
  final double? subtotal;
  final double total;

  /// الإجمالي قبل الضريبة: المحفوظ لو موجود، وإلا الإجمالي ناقص الضريبة.
  double get subtotalBeforeTax => subtotal ?? (total - taxAmount);
  final double paid;
  final double remaining;

  bool get isCredit => remaining > 0;

  bool get hasTax => taxAmount > 0;

  String get taxLabel =>
      'الضريبة ${taxRate.toStringAsFixed(taxRate % 1 == 0 ? 0 : 2)}%';

  String get dateText =>
      '${createdAt.year}/${_two(createdAt.month)}/${_two(createdAt.day)}';

  String get timeText => '${_two(createdAt.hour)}:${_two(createdAt.minute)}';

  factory InvoiceDocument.fromOrder(
    OrderEntity order, {
    String storeName = '',
    String storePhone = '',
    String storeAddress = '',
  }) {
    return InvoiceDocument(
      storeName: storeName,
      storePhone: storePhone,
      storeAddress: storeAddress,
      invoiceNumber: order.invoiceNumber,
      createdAt: order.createdAt,
      // نفس صيغة جدول المبيعات: العميل مش طريقة الدفع.
      customerName: order.customerName ?? 'بيع بدون اسم عميل',
      paymentLabel: switch (order.paymentMethod) {
        PaymentMethod.cash => 'نقدي',
        PaymentMethod.debt => 'آجل',
        PaymentMethod.card => 'بطاقة',
      },
      lines: [
        for (final item in order.items)
          InvoiceLine(
            productId: item.product.id,
            name: item.product.name,
            quantity: item.quantity,
            price: item.product.sellPrice,
            total: item.subtotal,
          ),
      ],
      subtotal: order.totalAmount - order.taxAmount,
      taxAmount: order.taxAmount,
      taxRate: order.taxRate,
      total: order.totalAmount,
      paid: order.paidAmount,
      remaining: order.remainingAmount,
    );
  }

  /// فاتورة من سجل بيع محفوظ (شاشة المبيعات السابقة).
  factory InvoiceDocument.fromSale(
    SaleRecord sale, {
    String storeName = '',
    String storePhone = '',
    String storeAddress = '',
  }) {
    return InvoiceDocument(
      storeName: storeName,
      storePhone: storePhone,
      storeAddress: storeAddress,
      invoiceNumber: sale.number,
      createdAt: sale.date,
      customerName: sale.customer ?? 'بيع بدون اسم عميل',
      paymentLabel: _paymentLabel(sale.paymentMethod),
      lines: [
        for (final line in sale.lines)
          InvoiceLine(
            productId: line.productId,
            name: line.name,
            quantity: line.quantity,
            price: line.price,
            total: line.price * line.quantity,
          ),
      ],
      subtotal: sale.total - sale.tax,
      taxAmount: sale.tax,
      taxRate: sale.taxRate,
      total: sale.total,
      paid: sale.paid,
      remaining: sale.remaining,
    );
  }

  /// سجل البيع بيحفظ اسم طريقة الدفع بالإنجليزي، والفاتورة بتتطبع بالعربي.
  static String _paymentLabel(String method) => switch (method) {
        'cash' => 'نقدي',
        'debt' => 'آجل',
        'card' => 'بطاقة',
        _ => method,
      };

  static String _two(int value) => value.toString().padLeft(2, '0');
}
