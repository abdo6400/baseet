import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';

import '../entities/stock_movement.dart';

abstract class StockMovementsRepository {
  /// كل الحركات، أو حركات صنف واحد لو اتبعت productId.
  Future<Either<Failure, List<StockMovement>>> list({String? productId});
}
