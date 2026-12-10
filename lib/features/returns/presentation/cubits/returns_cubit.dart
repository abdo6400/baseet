import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/sales_return.dart';
import '../../domain/usecases/create_return_usecase.dart';

class ReturnsState {
  final bool busy;
  final SalesReturn? done;
  final String? error;

  const ReturnsState({this.busy = false, this.done, this.error});
}

class ReturnsCubit extends Cubit<ReturnsState> {
  final CreateReturnUseCase createReturn;
  ReturnsCubit(this.createReturn) : super(const ReturnsState());

  /// ترجيع كميات محددة من الفاتورة.
  Future<void> returnItems({
    required String orderId,
    required Map<String, int> quantities,
    String? reason,
  }) =>
      _run(
        () => createReturn(
          CreateReturnParams(
            orderId: orderId,
            quantitiesByProduct: quantities,
            reason: reason,
          ),
        ),
      );

  /// إلغاء الفاتورة كلها: بترجع كل اللي لسه مرجعش.
  Future<void> voidSale(String orderId, {String? reason}) => _run(
        () => createReturn(
          CreateReturnParams(
            orderId: orderId,
            quantitiesByProduct: const {},
            isVoid: true,
            reason: reason,
          ),
        ),
      );

  Future<void> _run(Future<dynamic> Function() action) async {
    if (state.busy) return;
    emit(const ReturnsState(busy: true));
    final result = await action();
    if (isClosed) return;
    result.fold(
      (failure) => emit(ReturnsState(error: failure.message)),
      (SalesReturn saved) => emit(ReturnsState(done: saved)),
    );
  }
}
