import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/purchase.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/usecases/purchases_usecases.dart';

class PurchasesState {
  final List<Supplier> suppliers;
  final List<Purchase> purchases;
  final bool loading;
  final String? error;

  const PurchasesState({
    this.suppliers = const [],
    this.purchases = const [],
    this.loading = false,
    this.error,
  });

  double get totalDebt =>
      suppliers.fold<double>(0, (sum, supplier) => sum + supplier.totalDebt);
}

/// شاشة المشتريات: الموردين اللي بنشتري منهم، وفواتير الشراء اللي اتسجلت.
class PurchasesCubit extends Cubit<PurchasesState> {
  final GetSuppliersUseCase getSuppliers;
  final GetPurchasesUseCase getPurchases;
  final SaveSupplierUseCase saveSupplier;
  final PaySupplierUseCase paySupplier;

  PurchasesCubit(
    this.getSuppliers,
    this.getPurchases,
    this.saveSupplier,
    this.paySupplier,
  ) : super(const PurchasesState());

  Future<void> load() async {
    emit(
      PurchasesState(
        suppliers: state.suppliers,
        purchases: state.purchases,
        loading: true,
      ),
    );
    final suppliers = await getSuppliers();
    final purchases = await getPurchases();
    if (isClosed) return;
    String? error;
    suppliers.fold((failure) => error = failure.message, (_) {});
    purchases.fold((failure) => error ??= failure.message, (_) {});
    emit(
      PurchasesState(
        suppliers: suppliers.getOrElse(() => state.suppliers),
        purchases: purchases.getOrElse(() => state.purchases),
        error: error,
      ),
    );
  }

  /// بترجع رسالة الخطأ، أو null لو الحفظ نجح.
  Future<String?> addSupplier(SaveSupplierParams params) async {
    final result = await saveSupplier(params);
    if (result.isLeft()) {
      return result.fold((failure) => failure.message, (_) => null);
    }
    await load();
    return null;
  }

  /// بترجع رسالة الخطأ، أو null لو الدفعة نجحت.
  Future<String?> pay(String supplierId, double amount) async {
    final result = await paySupplier(
      PaySupplierParams(supplierId: supplierId, amount: amount),
    );
    final message = result.fold((failure) => failure.message, (_) => null);
    if (message == null) await load();
    return message;
  }
}
