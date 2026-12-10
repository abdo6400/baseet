import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/sales_return.dart';
import '../repositories/returns_repository.dart';

class CreateReturnParams extends Equatable {
  final String orderId;
  final Map<String, int> quantitiesByProduct;
  final String? reason;
  final bool isVoid;

  const CreateReturnParams({
    required this.orderId,
    required this.quantitiesByProduct,
    this.reason,
    this.isVoid = false,
  });

  @override
  List<Object?> get props => [orderId, quantitiesByProduct, reason, isVoid];
}

/// قواعد المرتجع: لازم فاتورة، وكميات موجبة، وإلغاء الفاتورة معناه ترجيع الكل.
class CreateReturnUseCase
    extends ParamsUseCase<SalesReturn, CreateReturnParams> {
  final ReturnsRepository repository;
  CreateReturnUseCase(this.repository);

  @override
  Future<Either<Failure, SalesReturn>> call(CreateReturnParams params) async {
    if (params.orderId.trim().isEmpty) {
      return const Left(ValidationFailure(message: 'validation.order_missing'));
    }
    if (!params.isVoid) {
      if (params.quantitiesByProduct.isEmpty) {
        return const Left(
          ValidationFailure(message: 'validation.return_empty'),
        );
      }
      for (final quantity in params.quantitiesByProduct.values) {
        if (quantity < 0) {
          return const Left(
            ValidationFailure(message: 'validation.return_empty'),
          );
        }
      }
    }
    return repository.createReturn(
      orderId: params.orderId,
      quantitiesByProduct: params.quantitiesByProduct,
      reason: params.reason,
      isVoid: params.isVoid,
    );
  }
}
