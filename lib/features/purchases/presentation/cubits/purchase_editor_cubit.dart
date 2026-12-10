import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/features/business/domain/usecases/business_usecases.dart';

import '../../domain/entities/purchase.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/usecases/purchases_usecases.dart';

/// سطر في الفاتورة اللي بتتكتب دلوقتي.
class PurchaseEditorLine {
  const PurchaseEditorLine({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCost,
  });

  final String productId;
  final String productName;
  final int quantity;
  final double unitCost;

  double get total => unitCost * quantity;

  PurchaseEditorLine copyWith({int? quantity, double? unitCost}) =>
      PurchaseEditorLine(
        productId: productId,
        productName: productName,
        quantity: quantity ?? this.quantity,
        unitCost: unitCost ?? this.unitCost,
      );
}

class PurchaseEditorState {
  final List<Supplier> suppliers;
  final List<ProductEntity> products;
  final List<PurchaseEditorLine> lines;
  final String? supplierId;
  final double paidAmount;
  final String paymentMethod;
  final bool loading;
  final bool saving;
  final String? error;

  const PurchaseEditorState({
    this.suppliers = const [],
    this.products = const [],
    this.lines = const [],
    this.supplierId,
    this.paidAmount = 0,
    this.paymentMethod = 'debt',
    this.loading = false,
    this.saving = false,
    this.error,
  });

  double get total => double.parse(
        lines.fold<double>(0, (s, l) => s + l.total).toStringAsFixed(2),
      );
  double get remaining => double.parse((total - paidAmount).toStringAsFixed(2));

  PurchaseEditorState copyWith({
    List<Supplier>? suppliers,
    List<ProductEntity>? products,
    List<PurchaseEditorLine>? lines,
    String? supplierId,
    double? paidAmount,
    String? paymentMethod,
    bool? loading,
    bool? saving,
    String? error,
  }) =>
      PurchaseEditorState(
        suppliers: suppliers ?? this.suppliers,
        products: products ?? this.products,
        lines: lines ?? this.lines,
        supplierId: supplierId ?? this.supplierId,
        paidAmount: paidAmount ?? this.paidAmount,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        loading: loading ?? this.loading,
        saving: saving ?? this.saving,
        error: error,
      );
}

/// تحرير فاتورة شراء: مورد + أصناف + المدفوع، وبعدين الحفظ.
class PurchaseEditorCubit extends Cubit<PurchaseEditorState> {
  final GetSuppliersUseCase getSuppliers;
  final SaveSupplierUseCase saveSupplier;
  final CreatePurchaseUseCase createPurchase;
  final LoadBusinessUseCase loadBusiness;

  PurchaseEditorCubit(
    this.getSuppliers,
    this.saveSupplier,
    this.createPurchase,
    this.loadBusiness,
  ) : super(const PurchaseEditorState());

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final suppliers = await getSuppliers();
    final business = await loadBusiness();
    if (isClosed) return;
    final loadedSuppliers = suppliers.getOrElse(() => state.suppliers);
    emit(
      state.copyWith(
        suppliers: loadedSuppliers,
        products: business.fold((_) => state.products, (data) => data.products),
        // لو فيه مورد واحد بس، بنختاره لوحده: المحل مش محتاج يدوس عليه كل فاتورة.
        supplierId: state.supplierId ??
            (loadedSuppliers.length == 1 ? loadedSuppliers.single.id : null),
        loading: false,
      ),
    );
  }

  void pickSupplier(String id) => emit(state.copyWith(supplierId: id));

  void setPaidAmount(double value) => emit(state.copyWith(paidAmount: value));

  void setPaymentMethod(String method) {
    // الكاش معناه إن الفاتورة اتدفعت كلها، فالآجل بس هو اللي بيسمح بالباقي.
    final paid = method == 'cash' ? state.total : state.paidAmount;
    emit(state.copyWith(paymentMethod: method, paidAmount: paid));
  }

  void addProduct(ProductEntity product) {
    final existing = state.lines.indexWhere((l) => l.productId == product.id);
    if (existing >= 0) {
      final lines = [...state.lines];
      lines[existing] = lines[existing].copyWith(
        quantity: lines[existing].quantity + 1,
      );
      emit(state.copyWith(lines: lines));
      return;
    }
    emit(
      state.copyWith(
        lines: [
          ...state.lines,
          PurchaseEditorLine(
            productId: product.id,
            productName: product.name,
            quantity: 1,
            unitCost: product.buyPrice,
          ),
        ],
      ),
    );
  }

  void changeQuantity(String productId, int delta) {
    final index = state.lines.indexWhere((l) => l.productId == productId);
    if (index < 0) return;
    final lines = [...state.lines];
    final next = lines[index].quantity + delta;
    if (next <= 0) {
      lines.removeAt(index);
    } else {
      lines[index] = lines[index].copyWith(quantity: next);
    }
    emit(state.copyWith(lines: lines));
  }

  void setUnitCost(String productId, double cost) {
    final index = state.lines.indexWhere((l) => l.productId == productId);
    if (index < 0) return;
    final lines = [...state.lines];
    lines[index] = lines[index].copyWith(unitCost: cost);
    emit(state.copyWith(lines: lines));
  }

  Future<String?> createSupplier(String name, String? phone) async {
    final result = await saveSupplier(
      SaveSupplierParams(name: name, phone: phone),
    );
    if (result.isLeft()) {
      return result.fold((failure) => failure.message, (_) => null);
    }
    final supplier = result.getOrElse(() => state.suppliers.first);
    await load();
    pickSupplier(supplier.id);
    return null;
  }

  /// بترجع رسالة الخطأ، أو null لو الفاتورة اتسجلت.
  Future<String?> submit() async {
    if (state.supplierId == null) return 'validation.supplier_missing';
    if (state.lines.isEmpty) return 'validation.purchase_empty';
    emit(state.copyWith(saving: true, error: null));
    final result = await createPurchase(
      CreatePurchaseParams(
        supplierId: state.supplierId!,
        lines: [
          for (final line in state.lines)
            PurchaseDraftLine(
              productId: line.productId,
              quantity: line.quantity,
              unitCost: line.unitCost,
            ),
        ],
        paidAmount:
            state.paymentMethod == 'cash' ? state.total : state.paidAmount,
        paymentMethod: state.paymentMethod,
      ),
    );
    if (isClosed) return null;
    emit(state.copyWith(saving: false));
    return result.fold((failure) => failure.message, (_) => null);
  }
}
