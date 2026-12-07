import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';
import 'package:baseet/features/reports/domain/entities/tax_summary.dart';
import 'package:baseet/features/reports/domain/repositories/reports_repository.dart';

class GetTaxSummaryParams extends Equatable {
  final ReportPeriod period;
  const GetTaxSummaryParams(this.period);
  @override
  List<Object?> get props => [period];
}

class GetTaxSummaryUseCase
    extends ParamsUseCase<TaxSummary, GetTaxSummaryParams> {
  final ReportsRepository repository;
  GetTaxSummaryUseCase(this.repository);

  @override
  Future<Either<Failure, TaxSummary>> call(GetTaxSummaryParams params) =>
      repository.getTaxSummary(params.period);
}
