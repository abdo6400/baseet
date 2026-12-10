import 'package:baseet/core/utils/money.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/services/tax_settings.dart';
import 'package:baseet/core/usecase/usecase.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';
import 'package:baseet/features/pos/domain/repositories/pos_repository.dart';

class ProcessCheckoutParams extends Equatable {
  final List<CartItemEntity> items;
  final PaymentMethod paymentMethod;
  final double paidAmount;
  final String? customerId, customerName, notes, receiptPath;

  /// الوردية المفتوحة والموظف اللي بيبيع. البيع من غير وردية مرفوض،
  /// عشان كل قرش في الدرج يبقى له وردية ومسؤول.
  final String shiftId;
  final String staffId;
  final String staffName;
  const ProcessCheckoutParams({
    required this.items,
    required this.paymentMethod,
    this.paidAmount = 0,
    this.customerId,
    this.customerName,
    this.notes,
    this.receiptPath,
    this.shiftId = '',
    this.staffId = '',
    this.staffName = '',
  });
  @override
  List<Object?> get props => [
        items,
        paymentMethod,
        paidAmount,
        customerId,
        customerName,
        notes,
        receiptPath,
        shiftId,
        staffId,
        staffName,
      ];
}

class ProcessCheckoutUseCase
    extends ParamsUseCase<OrderEntity, ProcessCheckoutParams> {
  final PosRepository repository;
  final OperationContext context;

  /// من غيرها الفاتورة بتطلع بدون ضريبة (زي الاختبارات).
  final TaxSettingsStore? taxSettings;
  ProcessCheckoutUseCase(this.repository, this.context, {this.taxSettings});

  @override
  Future<Either<Failure, OrderEntity>> call(
    ProcessCheckoutParams params,
  ) async {
    // الوردية المفتوحة شرط في طبقة البيانات نفسها (الفاتورة لازم تلاقي
    // وردية مفتوحة بنفس الرقم)، والواجهة بتمنع الدفع قبل كده أصلًا.
    if (params.items.isEmpty ||
        params.items.any(
          (item) =>
              item.quantity <= 0 ||
              !item.customPrice.isFinite ||
              item.customPrice < 0 ||
              item.customPrice > 1000000000 ||
              item.quantity > 1000000,
        )) {
      return const Left(ValidationFailure(message: 'validation.invalid_cart'));
    }
    final subtotal = params.items.fold<int>(
          0,
          (sum, item) => sum + Money.cents(item.customPrice) * item.quantity,
        ) /
        100;
    // الضريبة بتتحسب هنا، عشان الفاتورة المحفوظة هي المصدر الوحيد للحقيقة.
    final tax =
        taxSettings == null ? const TaxSettings() : await taxSettings!.read();
    final taxAmount = tax.taxFor(subtotal);
    final total = Money.round(subtotal + taxAmount);
    if (!total.isFinite ||
        !params.paidAmount.isFinite ||
        params.paidAmount < 0 ||
        (params.paymentMethod == PaymentMethod.debt &&
            params.paidAmount > total)) {
      return const Left(
        ValidationFailure(message: 'validation.invalid_amount'),
      );
    }
    final debt = params.paymentMethod == PaymentMethod.debt;
    if (debt && (params.customerId == null || params.customerId!.isEmpty)) {
      return const Left(
        ValidationFailure(message: 'validation.customer_required'),
      );
    }
    final invoice = context.newId('INV');
    return repository.checkout(
      OrderEntity(
        id: invoice,
        invoiceNumber: invoice,
        items: List.unmodifiable(params.items),
        totalAmount: total,
        taxAmount: taxAmount,
        taxRate: tax.active ? tax.ratePercent : 0,
        paidAmount: debt ? Money.round(params.paidAmount) : total,
        remainingAmount: debt ? Money.round(total - params.paidAmount) : 0,
        paymentMethod: params.paymentMethod,
        customerId: debt ? params.customerId : null,
        customerName: debt ? params.customerName : null,
        createdAt: context.now(),
        notes: params.notes,
        receiptPath: params.receiptPath,
        shiftId: params.shiftId,
        staffId: params.staffId,
        staffName: params.staffName,
      ),
    );
  }
}
