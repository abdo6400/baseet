import 'package:baseet/features/reports/domain/entities/end_of_day_report.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';
import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/features/reports/domain/entities/report_summary_entity.dart';
import 'package:baseet/features/reports/domain/entities/tax_summary.dart';

abstract class ReportsRepository {
  Future<Either<Failure, ReportSummaryEntity>> getReportSummary(
    ReportPeriod period,
  );

  Future<Either<Failure, TaxSummary>> getTaxSummary(ReportPeriod period);

  /// تقرير يوم كامل: المبيعات بطرق الدفع، المرتجعات، الورديات، والموظفين.
  Future<Either<Failure, EndOfDayReport>> endOfDay(DateTime day);
}
