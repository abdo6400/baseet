import 'package:get_it/get_it.dart';

import 'package:baseet/features/staff/data/datasources/staff_local_datasource.dart';
import 'package:baseet/features/staff/data/repositories/staff_repository_impl.dart';
import 'package:baseet/features/staff/domain/repositories/staff_repository.dart';
import 'package:baseet/features/staff/domain/usecases/staff_usecases.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_cubit.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_session_cubit.dart';

void initStaffLocator(GetIt sl) {
  sl.registerLazySingleton(() => StaffLocalDataSource(sl(), sl(), sl()));
  sl.registerLazySingleton<StaffRepository>(() => StaffRepositoryImpl(sl()));

  sl.registerLazySingleton(() => GetStaffUseCase(sl()));
  sl.registerLazySingleton(() => SaveStaffUseCase(sl()));
  sl.registerLazySingleton(() => DeleteStaffUseCase(sl()));
  sl.registerLazySingleton(() => VerifyStaffPinUseCase(sl()));
  sl.registerLazySingleton(() => GetStaffSessionUseCase(sl()));
  sl.registerLazySingleton(() => SetStaffSessionUseCase(sl()));

  sl.registerFactory(() => StaffCubit(
        getStaff: sl(),
        saveStaff: sl(),
        deleteStaff: sl(),
      ));
  // الجلسة واحدة على مستوى البرنامج: كل الشاشات بتقرا منها مين بيبيع.
  sl.registerLazySingleton(() => StaffSessionCubit(
        getSession: sl(),
        setSession: sl(),
        verifyPin: sl(),
      ));
}
