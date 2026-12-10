import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/shift.dart';
import '../../domain/usecases/shift_usecases.dart';

enum ShiftsStatus { initial, loading, ready, saving, error }

class ShiftsState extends Equatable {
  final ShiftsStatus status;
  final Shift? current;
  final ShiftTotals currentTotals;
  final List<Shift> history;
  final String? error;

  const ShiftsState({
    this.status = ShiftsStatus.initial,
    this.current,
    this.currentTotals = ShiftTotals.empty,
    this.history = const [],
    this.error,
  });

  bool get hasOpenShift => current?.isOpen ?? false;

  ShiftsState copyWith({
    ShiftsStatus? status,
    Shift? current,
    bool clearCurrent = false,
    ShiftTotals? currentTotals,
    List<Shift>? history,
    String? error,
    bool clearError = false,
  }) {
    return ShiftsState(
      status: status ?? this.status,
      current: clearCurrent ? null : (current ?? this.current),
      currentTotals: currentTotals ?? this.currentTotals,
      history: history ?? this.history,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, current, currentTotals, history, error];
}

/// وردية واحدة مفتوحة على الجهاز. الكاشير بيفتحها برصيد الدرج، وبيقفلها
/// بجرد فعلي، والفرق بيتسجل.
class ShiftsCubit extends Cubit<ShiftsState> {
  final GetCurrentShiftUseCase getCurrent;
  final GetShiftsUseCase getShifts;
  final GetShiftTotalsUseCase getTotals;
  final OpenShiftUseCase openShift;
  final CloseShiftUseCase closeShift;

  ShiftsCubit({
    required this.getCurrent,
    required this.getShifts,
    required this.getTotals,
    required this.openShift,
    required this.closeShift,
  }) : super(const ShiftsState());

  Future<void> load() async {
    emit(state.copyWith(status: ShiftsStatus.loading, clearError: true));
    final currentResult = await getCurrent();
    final historyResult = await getShifts(40);

    Shift? current;
    ShiftTotals totals = ShiftTotals.empty;
    var error = currentResult.fold((failure) => failure.message, (shift) {
      current = shift;
      return null;
    });
    if (current != null) {
      final totalsResult = await getTotals(current!.id);
      totalsResult.fold((_) {}, (value) => totals = value);
    }

    emit(
      ShiftsState(
        status: error == null ? ShiftsStatus.ready : ShiftsStatus.error,
        current: current,
        currentTotals: totals,
        history: historyResult.fold(
          (failure) => const <Shift>[],
          (list) => list,
        ),
        error: error,
      ),
    );
  }

  Future<bool> open({
    required String staffId,
    required String staffName,
    required double openingCash,
  }) async {
    emit(state.copyWith(status: ShiftsStatus.saving, clearError: true));
    final result = await openShift(
      OpenShiftParams(
        staffId: staffId,
        staffName: staffName,
        openingCash: openingCash,
      ),
    );
    if (result.isLeft()) {
      result.fold(
        (failure) => emit(
          state.copyWith(status: ShiftsStatus.error, error: failure.message),
        ),
        (_) {},
      );
      return false;
    }
    await load();
    return true;
  }

  Future<Shift?> closeCurrent({
    required double countedCash,
    required String closedById,
    required String closedByName,
    String? notes,
  }) async {
    final shift = state.current;
    if (shift == null) return null;
    emit(state.copyWith(status: ShiftsStatus.saving, clearError: true));
    final result = await closeShift(
      CloseShiftParams(
        shiftId: shift.id,
        countedCash: countedCash,
        closedById: closedById,
        closedByName: closedByName,
        notes: notes,
      ),
    );
    Shift? closed;
    if (result.isLeft()) {
      result.fold(
        (failure) => emit(
          state.copyWith(status: ShiftsStatus.error, error: failure.message),
        ),
        (_) {},
      );
      return null;
    }
    result.fold((_) {}, (value) => closed = value);
    await load();
    return closed;
  }

  /// بعد أي بيع أو مرتجع أو سند قبض، أرقام الوردية بتتغير.
  Future<void> refreshTotals() async {
    final shift = state.current;
    if (shift == null) return;
    final result = await getTotals(shift.id);
    result.fold((_) {}, (totals) {
      emit(state.copyWith(currentTotals: totals));
    });
  }
}
