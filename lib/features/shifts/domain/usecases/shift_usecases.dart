import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/shift.dart';
import '../repositories/shift_repository.dart';

class OpenShiftParams extends Equatable {
  final String staffId;
  final String staffName;
  final double openingCash;

  const OpenShiftParams({
    required this.staffId,
    required this.staffName,
    required this.openingCash,
  });

  @override
  List<Object?> get props => [staffId, staffName, openingCash];
}

class CloseShiftParams extends Equatable {
  final String shiftId;
  final double countedCash;
  final String closedById;
  final String closedByName;
  final String? notes;

  const CloseShiftParams({
    required this.shiftId,
    required this.countedCash,
    required this.closedById,
    required this.closedByName,
    this.notes,
  });

  @override
  List<Object?> get props => [
        shiftId,
        countedCash,
        closedById,
        closedByName,
        notes,
      ];
}

class GetCurrentShiftUseCase extends NoParamsUseCase<Shift?> {
  final ShiftRepository repository;
  GetCurrentShiftUseCase(this.repository);

  @override
  Future<Either<Failure, Shift?>> call() => repository.current();
}

class GetShiftsUseCase extends ParamsUseCase<List<Shift>, int> {
  final ShiftRepository repository;
  GetShiftsUseCase(this.repository);

  @override
  Future<Either<Failure, List<Shift>>> call(int params) =>
      repository.list(limit: params);
}

class GetShiftTotalsUseCase extends ParamsUseCase<ShiftTotals, String> {
  final ShiftRepository repository;
  GetShiftTotalsUseCase(this.repository);

  @override
  Future<Either<Failure, ShiftTotals>> call(String params) =>
      repository.totals(params);
}

class GetShiftInvoicesUseCase
    extends ParamsUseCase<List<ShiftInvoice>, String> {
  final ShiftRepository repository;
  GetShiftInvoicesUseCase(this.repository);

  @override
  Future<Either<Failure, List<ShiftInvoice>>> call(String params) =>
      repository.invoices(params);
}

class OpenShiftUseCase extends ParamsUseCase<Shift, OpenShiftParams> {
  final ShiftRepository repository;
  OpenShiftUseCase(this.repository);

  @override
  Future<Either<Failure, Shift>> call(OpenShiftParams params) async {
    if (params.staffId.isEmpty) {
      return const Left(ValidationFailure(message: 'shift.error_staff'));
    }
    if (!params.openingCash.isFinite ||
        params.openingCash < 0 ||
        params.openingCash > 100000000) {
      return const Left(ValidationFailure(message: 'shift.error_amount'));
    }
    return repository.open(
      staffId: params.staffId,
      staffName: params.staffName,
      openingCash: params.openingCash,
    );
  }
}

class CloseShiftUseCase extends ParamsUseCase<Shift, CloseShiftParams> {
  final ShiftRepository repository;
  CloseShiftUseCase(this.repository);

  @override
  Future<Either<Failure, Shift>> call(CloseShiftParams params) async {
    if (!params.countedCash.isFinite ||
        params.countedCash < 0 ||
        params.countedCash > 100000000) {
      return const Left(ValidationFailure(message: 'shift.error_amount'));
    }
    return repository.close(
      shiftId: params.shiftId,
      countedCash: params.countedCash,
      closedById: params.closedById,
      closedByName: params.closedByName,
      notes: params.notes,
    );
  }
}
