import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/supplier_statement.dart';
import '../../domain/usecases/purchases_usecases.dart';

class SupplierStatementState {
  final SupplierStatement? statement;
  final bool loading;
  final String? error;

  const SupplierStatementState({
    this.statement,
    this.loading = false,
    this.error,
  });
}

/// كشف حساب مورد: فواتير الشراء والدفعات والرصيد بعد كل حركة.
class SupplierStatementCubit extends Cubit<SupplierStatementState> {
  final GetSupplierStatementUseCase getStatement;
  final String supplierId;

  SupplierStatementCubit(this.getStatement, this.supplierId)
      : super(const SupplierStatementState());

  Future<void> load() async {
    emit(const SupplierStatementState(loading: true));
    final result = await getStatement(supplierId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(SupplierStatementState(error: failure.message)),
      (statement) => emit(SupplierStatementState(statement: statement)),
    );
  }
}
