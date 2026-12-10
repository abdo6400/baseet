import 'package:equatable/equatable.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';
import 'package:baseet/features/pos/presentation/blocs/checkout/checkout_event.dart';

enum CheckoutStatus { initial, submitting, success, error }

class CheckoutState extends Equatable {
  final CheckoutStatus status;
  final PaymentMethod paymentMethod;
  final String? customerId;
  final String? customerName;
  final double paidAmount;

  /// الفلوس اللي اتقبضت فعلاً من العميل في الدفع النقدي.
  final double receivedCash;
  final OrderEntity? completedOrder;
  final String? errorMessage;

  /// الكاشير دوس «دفع وطباعة» ولا «دفع وحفظ».
  final CheckoutAction action;

  const CheckoutState({
    this.status = CheckoutStatus.initial,
    this.paymentMethod = PaymentMethod.cash,
    this.customerId,
    this.customerName,
    this.paidAmount = 0.0,
    this.receivedCash = 0.0,
    this.completedOrder,
    this.errorMessage,
    this.action = CheckoutAction.print,
  });

  CheckoutState copyWith({
    CheckoutStatus? status,
    PaymentMethod? paymentMethod,
    String? customerId,
    String? customerName,
    double? paidAmount,
    double? receivedCash,
    OrderEntity? completedOrder,
    String? errorMessage,
    CheckoutAction? action,
  }) {
    return CheckoutState(
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      paidAmount: paidAmount ?? this.paidAmount,
      receivedCash: receivedCash ?? this.receivedCash,
      completedOrder: completedOrder ?? this.completedOrder,
      errorMessage: errorMessage,
      action: action ?? this.action,
    );
  }

  @override
  List<Object?> get props => [
        status,
        paymentMethod,
        customerId,
        customerName,
        paidAmount,
        receivedCash,
        completedOrder,
        errorMessage,
        action,
      ];
}
