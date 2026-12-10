import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';

class OrderModel extends OrderEntity {
  const OrderModel({
    required super.id,
    required super.invoiceNumber,
    required super.items,
    required super.totalAmount,
    super.taxAmount,
    super.taxRate,
    required super.paidAmount,
    required super.remainingAmount,
    required super.paymentMethod,
    super.customerId,
    super.customerName,
    required super.createdAt,
    super.notes,
    super.receiptPath,
    super.shiftId,
    super.staffId,
    super.staffName,
  });

  factory OrderModel.fromMap(
    Map<String, dynamic> map,
    List<CartItemEntity> items,
  ) {
    return OrderModel(
      id: map['id'] as String,
      invoiceNumber: map['invoiceNumber'] as String,
      items: items,
      totalAmount: (map['totalAmount'] as num).toDouble(),
      taxAmount: ((map['taxAmount'] as num?) ?? 0).toDouble(),
      taxRate: ((map['taxRate'] as num?) ?? 0).toDouble(),
      paidAmount: (map['paidAmount'] as num).toDouble(),
      remainingAmount: (map['remainingAmount'] as num).toDouble(),
      paymentMethod: PaymentMethod.values.firstWhere(
        (p) => p.name == map['paymentMethod'],
        orElse: () => PaymentMethod.cash,
      ),
      customerId: map['customerId'] as String?,
      customerName: map['customerName'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      notes: map['notes'] as String?,
      receiptPath: map['receiptPath'] as String?,
      shiftId: map['shiftId'] as String?,
      staffId: map['staffId'] as String?,
      staffName: map['staffName'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'totalAmount': totalAmount,
      'taxAmount': taxAmount,
      'taxRate': taxRate,
      'paidAmount': paidAmount,
      'remainingAmount': remainingAmount,
      'paymentMethod': paymentMethod.name,
      'customerId': customerId,
      'customerName': customerName,
      'createdAt': createdAt.toIso8601String(),
      'notes': notes,
      'receiptPath': receiptPath,
      'shiftId': shiftId,
      'staffId': staffId,
      'staffName': staffName,
    };
  }

  factory OrderModel.fromEntity(OrderEntity entity) {
    return OrderModel(
      id: entity.id,
      invoiceNumber: entity.invoiceNumber,
      items: entity.items,
      totalAmount: entity.totalAmount,
      taxAmount: entity.taxAmount,
      taxRate: entity.taxRate,
      paidAmount: entity.paidAmount,
      remainingAmount: entity.remainingAmount,
      paymentMethod: entity.paymentMethod,
      customerId: entity.customerId,
      customerName: entity.customerName,
      createdAt: entity.createdAt,
      notes: entity.notes,
      receiptPath: entity.receiptPath,
      shiftId: entity.shiftId,
      staffId: entity.staffId,
      staffName: entity.staffName,
    );
  }
}
