import 'package:get_it/get_it.dart';

import 'package:baseet/features/shifts/data/datasources/shift_local_datasource.dart';
import 'package:baseet/features/shifts/data/repositories/shift_repository_impl.dart';
import 'package:baseet/features/shifts/domain/repositories/shift_repository.dart';
import 'package:baseet/features/shifts/domain/usecases/shift_usecases.dart';
import 'package:baseet/features/shifts/presentation/cubits/shift_detail_cubit.dart';
import 'package:baseet/features/shifts/presentation/cubits/shifts_cubit.dart';

void initShiftsLocator(GetIt sl) {
  sl.registerLazySingleton(() => ShiftLocalDataSource(sl(), sl(), sl()));
  sl.registerLazySingleton<ShiftRepository>(() => ShiftRepositoryImpl(sl()));

  sl.registerLazySingleton(() => GetCurrentShiftUseCase(sl()));
  sl.registerLazySingleton(() => GetShiftsUseCase(sl()));
  sl.registerLazySingleton(() => GetShiftTotalsUseCase(sl()));
  sl.registerLazySingleton(() => GetShiftInvoicesUseCase(sl()));
  sl.registerLazySingleton(() => OpenShiftUseCase(sl()));
  sl.registerLazySingleton(() => CloseShiftUseCase(sl()));

  // الوردية المفتوحة مشترك فيها بين الكاشير وشاشة الورديات.
  sl.registerLazySingleton(() => ShiftsCubit(
        getCurrent: sl(),
        getShifts: sl(),
        getTotals: sl(),
        openShift: sl(),
        closeShift: sl(),
      ));
  sl.registerFactory(
      () => ShiftDetailCubit(getTotals: sl(), getInvoices: sl()));
}
