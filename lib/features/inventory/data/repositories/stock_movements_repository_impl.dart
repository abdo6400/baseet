import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';

import '../../domain/entities/stock_movement.dart';
import '../../domain/repositories/stock_movements_repository.dart';
import '../datasources/stock_movements_local_datasource.dart';

class StockMovementsRepositoryImpl implements StockMovementsRepository {
  final StockMovementsLocalDataSource source;
  StockMovementsRepositoryImpl(this.source);

  @override
  Future<Either<Failure, List<StockMovement>>> list({String? productId}) =>
      repositoryCall(() => source.list(productId: productId));
}
