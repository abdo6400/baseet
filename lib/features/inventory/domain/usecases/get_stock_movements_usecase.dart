import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/stock_movement.dart';
import '../repositories/stock_movements_repository.dart';

class GetStockMovementsUseCase
    extends ParamsUseCase<List<StockMovement>, String?> {
  final StockMovementsRepository repository;
  GetStockMovementsUseCase(this.repository);
  @override
  Future<Either<Failure, List<StockMovement>>> call(String? productId) =>
      repository.list(productId: productId);
}
