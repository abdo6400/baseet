import 'package:baseet/features/licensing/data/datasources/license_local_datasource.dart';
import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:baseet/features/licensing/domain/services/activation_public_key.dart';
import 'package:baseet/features/licensing/domain/services/license_service.dart';
import 'package:baseet/features/licensing/domain/services/license_store.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:get_it/get_it.dart';

void initLicenseLocator(GetIt sl) {
  sl.registerLazySingleton(() => LicenseLocalDataSource(sl()));
  // المجال بيتكلم مع الواجهة، والتنفيذ في الداتا.
  sl.registerLazySingleton<LicenseStore>(() => sl<LicenseLocalDataSource>());
  sl.registerLazySingleton(() => ActivationVerifier(kActivationPublicKey));
  sl.registerLazySingleton(() => LicenseService(sl(), sl()));
  sl.registerLazySingleton(
    () => LicenseCubit(() => sl<LicenseService>().status()),
  );
}
