import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/end_of_day_report.dart';
import '../repositories/reports_repository.dart';

class EndOfDayParams extends Equatable {
  final DateTime day;
  const EndOfDayParams(this.day);

  @override
  List<Object?> get props => [day];
}

class GetEndOfDayUseCase extends ParamsUseCase<EndOfDayReport, EndOfDayParams> {
  final ReportsRepository repository;
  GetEndOfDayUseCase(this.repository);

  @override
  Future<Either<Failure, EndOfDayReport>> call(EndOfDayParams params) =>
      repository.endOfDay(params.day);
}
