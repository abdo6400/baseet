import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';

import '../../../domain/entities/stock_movement.dart';
import '../../../domain/usecases/get_inventory_usecase.dart';
import '../../../domain/usecases/get_stock_movements_usecase.dart';

class StockMovementsState {
  final List<StockMovement> movements;
  final List<ProductEntity> products;

  /// فلتر الصنف: null يعني كل الأصناف.
  final String? productId;
  final bool loading;
  final String? error;

  const StockMovementsState({
    this.movements = const [],
    this.products = const [],
    this.productId,
    this.loading = false,
    this.error,
  });

  /// كام حبة دخلت وكام خرجت في القايمة المعروضة.
  int get totalIn =>
      movements.where((m) => m.isIn).fold<int>(0, (sum, m) => sum + m.quantity);
  int get totalOut => movements
      .where((m) => !m.isIn)
      .fold<int>(0, (sum, m) => sum - m.quantity);
}

/// سجل حركة المخزون: كل حبة دخلت أو خرجت، والرصيد بعدها.
class StockMovementsCubit extends Cubit<StockMovementsState> {
  final GetStockMovementsUseCase getMovements;
  final GetInventoryUseCase getInventory;

  StockMovementsCubit(this.getMovements, this.getInventory)
      : super(const StockMovementsState());

  Future<void> load({String? productId, bool keepFilter = true}) async {
    final filter = keepFilter ? (productId ?? state.productId) : null;
    emit(
      StockMovementsState(
        movements: state.movements,
        products: state.products,
        productId: filter,
        loading: true,
      ),
    );

    final products = await getInventory(const GetInventoryParams());
    final movements = await getMovements(filter);
    if (isClosed) return;

    String? error;
    products.fold((failure) => error = failure.message, (_) {});
    movements.fold((failure) => error ??= failure.message, (_) {});

    emit(
      StockMovementsState(
        movements: movements.getOrElse(() => state.movements),
        products: products.getOrElse(() => state.products),
        productId: filter,
        error: error,
      ),
    );
  }
}
