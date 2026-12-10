import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/end_of_day_report.dart';
import '../../domain/usecases/get_end_of_day_usecase.dart';

enum EndOfDayStatus { initial, loading, ready, error }

class EndOfDayState extends Equatable {
  final EndOfDayStatus status;
  final DateTime day;
  final EndOfDayReport? report;
  final String? error;

  const EndOfDayState({
    this.status = EndOfDayStatus.initial,
    required this.day,
    this.report,
    this.error,
  });

  EndOfDayState copyWith({
    EndOfDayStatus? status,
    DateTime? day,
    EndOfDayReport? report,
    String? error,
  }) {
    return EndOfDayState(
      status: status ?? this.status,
      day: day ?? this.day,
      report: report ?? this.report,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, day, report, error];
}

/// تقرير آخر اليوم: يوم واحد، كل الأرقام، والورديات.
class EndOfDayCubit extends Cubit<EndOfDayState> {
  final GetEndOfDayUseCase getReport;

  EndOfDayCubit({required this.getReport, DateTime? day})
      : super(EndOfDayState(day: day ?? DateTime.now()));

  Future<void> load([DateTime? day]) async {
    final target = day ?? state.day;
    emit(
      state.copyWith(status: EndOfDayStatus.loading, day: target, error: null),
    );
    final result = await getReport(EndOfDayParams(target));
    result.fold(
      (failure) => emit(
        state.copyWith(status: EndOfDayStatus.error, error: failure.message),
      ),
      (report) =>
          emit(state.copyWith(status: EndOfDayStatus.ready, report: report)),
    );
  }
}
