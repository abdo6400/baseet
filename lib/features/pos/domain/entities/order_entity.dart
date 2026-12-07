import 'package:equatable/equatable.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';

class OrderEntity extends Equatable {
  final String id;
  final String invoiceNumber;
  final List<CartItemEntity> items;
  final double totalAmount;

  /// الضريبة اللي على الفاتورة، ونسبتها وقت البيع.
  final double taxAmount;
  final double taxRate;
  final double paidAmount;
  final double remainingAmount;
  final PaymentMethod paymentMethod;
  final String? customerId;
  final String? customerName;
  final DateTime createdAt;
  final String? notes;
  final String? receiptPath;

  const OrderEntity({
    required this.id,
    required this.invoiceNumber,
    required this.items,
    required this.totalAmount,
    this.taxAmount = 0,
    this.taxRate = 0,
    required this.paidAmount,
    required this.remainingAmount,
    required this.paymentMethod,
    this.customerId,
    this.customerName,
    required this.createdAt,
    this.notes,
    this.receiptPath,
  });

  @override
  List<Object?> get props => [
        id,
        invoiceNumber,
        items,
        totalAmount,
        taxAmount,
        taxRate,
        paidAmount,
        remainingAmount,
        paymentMethod,
        customerId,
        customerName,
        createdAt,
        notes,
        receiptPath,
      ];
}
