import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';

import '../entities/sales_return.dart';

abstract class ReturnsRepository {
  /// مرتجع جزئي أو كامل لفاتورة.
  Future<Either<Failure, SalesReturn>> createReturn({
    required String orderId,
    required Map<String, int> quantitiesByProduct,
    String? reason,
    bool isVoid,
  });
}
