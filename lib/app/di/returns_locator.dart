import 'package:get_it/get_it.dart';
import 'package:baseet/features/returns/data/datasources/returns_local_datasource.dart';
import 'package:baseet/features/returns/data/repositories/returns_repository_impl.dart';
import 'package:baseet/features/returns/domain/repositories/returns_repository.dart';
import 'package:baseet/features/returns/domain/usecases/create_return_usecase.dart';
import 'package:baseet/features/returns/presentation/cubits/returns_cubit.dart';

void initReturnsLocator(GetIt sl) {
  sl.registerLazySingleton(() => ReturnsLocalDataSource(sl(), sl(), sl()));
  sl.registerLazySingleton<ReturnsRepository>(
    () => ReturnsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => CreateReturnUseCase(sl()));
  sl.registerFactory(() => ReturnsCubit(sl()));
}
