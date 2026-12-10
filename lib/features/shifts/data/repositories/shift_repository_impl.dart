import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';

import '../datasources/shift_local_datasource.dart';
import '../../domain/entities/shift.dart';
import '../../domain/repositories/shift_repository.dart';

class ShiftRepositoryImpl implements ShiftRepository {
  final ShiftLocalDataSource local;
  ShiftRepositoryImpl(this.local);

  @override
  Future<Either<Failure, Shift?>> current() => repositoryCall(local.current);

  @override
  Future<Either<Failure, Shift>> open({
    required String staffId,
    required String staffName,
    required double openingCash,
  }) =>
      repositoryCall(
        () => local.open(
          staffId: staffId,
          staffName: staffName,
          openingCash: openingCash,
        ),
      );

  @override
  Future<Either<Failure, Shift>> close({
    required String shiftId,
    required double countedCash,
    required String closedById,
    required String closedByName,
    String? notes,
  }) =>
      repositoryCall(
        () => local.close(
          shiftId: shiftId,
          countedCash: countedCash,
          closedById: closedById,
          closedByName: closedByName,
          notes: notes,
        ),
      );

  @override
  Future<Either<Failure, List<Shift>>> list({int limit = 60}) =>
      repositoryCall(() => local.list(limit: limit));

  @override
  Future<Either<Failure, ShiftTotals>> totals(String shiftId) =>
      repositoryCall(() => local.totals(shiftId));

  @override
  Future<Either<Failure, List<ShiftInvoice>>> invoices(String shiftId) =>
      repositoryCall(() => local.invoices(shiftId));
}
