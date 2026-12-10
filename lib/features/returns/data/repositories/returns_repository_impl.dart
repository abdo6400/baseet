import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';

import '../../domain/entities/sales_return.dart';
import '../../domain/repositories/returns_repository.dart';
import '../datasources/returns_local_datasource.dart';

class ReturnsRepositoryImpl implements ReturnsRepository {
  final ReturnsLocalDataSource source;
  ReturnsRepositoryImpl(this.source);

  @override
  Future<Either<Failure, SalesReturn>> createReturn({
    required String orderId,
    required Map<String, int> quantitiesByProduct,
    String? reason,
    bool isVoid = false,
  }) =>
      repositoryCall(
        () => source.createReturn(
          orderId: orderId,
          quantitiesByProduct: quantitiesByProduct,
          reason: reason,
          isVoid: isVoid,
        ),
      );
}
