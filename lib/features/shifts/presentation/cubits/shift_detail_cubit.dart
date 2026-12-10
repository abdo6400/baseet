import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/shift.dart';
import '../../domain/usecases/shift_usecases.dart';

class ShiftDetailState extends Equatable {
  final bool loading;
  final ShiftTotals totals;
  final List<ShiftInvoice> invoices;
  final String? error;

  const ShiftDetailState({
    this.loading = false,
    this.totals = ShiftTotals.empty,
    this.invoices = const [],
    this.error,
  });

  @override
  List<Object?> get props => [loading, totals, invoices, error];
}

/// تفاصيل وردية واحدة: أرقامها والفواتير اللي اتباعت فيها.
class ShiftDetailCubit extends Cubit<ShiftDetailState> {
  final GetShiftTotalsUseCase getTotals;
  final GetShiftInvoicesUseCase getInvoices;

  ShiftDetailCubit({required this.getTotals, required this.getInvoices})
      : super(const ShiftDetailState());

  Future<void> load(String shiftId) async {
    emit(const ShiftDetailState(loading: true));
    final totalsResult = await getTotals(shiftId);
    final invoicesResult = await getInvoices(shiftId);
    totalsResult.fold(
      (failure) => emit(ShiftDetailState(error: failure.message)),
      (totals) => emit(
        ShiftDetailState(
          totals: totals,
          invoices: invoicesResult.fold(
            (_) => const <ShiftInvoice>[],
            (list) => list,
          ),
        ),
      ),
    );
  }
}
