import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/report_period.dart';
import '../../domain/entities/tax_summary.dart';
import '../../domain/usecases/get_tax_summary_usecase.dart';

class TaxReportState {
  final ReportPeriod period;
  final TaxSummary summary;
  final bool loading;
  final String? error;

  const TaxReportState({
    this.period = ReportPeriod.today,
    this.summary = const TaxSummary(),
    this.loading = false,
    this.error,
  });
}

/// تقرير الضريبة: المحصل على الفواتير ناقص ضريبة المرتجعات.
class TaxReportCubit extends Cubit<TaxReportState> {
  final GetTaxSummaryUseCase getTaxSummary;
  TaxReportCubit(this.getTaxSummary) : super(const TaxReportState());

  Future<void> load({ReportPeriod? period}) async {
    final selected = period ?? state.period;
    emit(
      TaxReportState(period: selected, summary: state.summary, loading: true),
    );
    final result = await getTaxSummary(GetTaxSummaryParams(selected));
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        TaxReportState(
          period: selected,
          summary: state.summary,
          error: failure.message,
        ),
      ),
      (summary) => emit(TaxReportState(period: selected, summary: summary)),
    );
  }
}
