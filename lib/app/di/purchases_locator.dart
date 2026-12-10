import 'package:get_it/get_it.dart';
import 'package:baseet/features/purchases/data/datasources/purchases_local_datasource.dart';
import 'package:baseet/features/purchases/data/repositories/purchases_repository_impl.dart';
import 'package:baseet/features/purchases/domain/repositories/purchases_repository.dart';
import 'package:baseet/features/purchases/domain/usecases/purchases_usecases.dart';
import 'package:baseet/features/purchases/presentation/cubits/purchase_editor_cubit.dart';
import 'package:baseet/features/purchases/presentation/cubits/purchases_cubit.dart';
import 'package:baseet/features/purchases/presentation/cubits/supplier_statement_cubit.dart';

void initPurchasesLocator(GetIt sl) {
  sl.registerLazySingleton(() => PurchasesLocalDataSource(sl(), sl(), sl()));
  sl.registerLazySingleton<PurchasesRepository>(
    () => PurchasesRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetSuppliersUseCase(sl()));
  sl.registerLazySingleton(() => SaveSupplierUseCase(sl()));
  sl.registerLazySingleton(() => GetPurchasesUseCase(sl()));
  sl.registerLazySingleton(() => CreatePurchaseUseCase(sl()));
  sl.registerLazySingleton(() => PaySupplierUseCase(sl()));
  sl.registerLazySingleton(() => TotalSupplierDebtUseCase(sl()));
  sl.registerLazySingleton(() => GetSupplierStatementUseCase(sl()));
  sl.registerFactoryParam<SupplierStatementCubit, String, void>(
    (supplierId, _) => SupplierStatementCubit(sl(), supplierId),
  );
  sl.registerFactory(() => PurchasesCubit(sl(), sl(), sl(), sl()));
  sl.registerFactory(() => PurchaseEditorCubit(sl(), sl(), sl(), sl()));
}
