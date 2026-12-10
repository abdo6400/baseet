import 'package:get_it/get_it.dart';

import 'package:baseet/features/audit/data/datasources/audit_local_datasource.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/data/repositories/audit_repository_impl.dart';
import 'package:baseet/features/audit/domain/repositories/audit_repository.dart';
import 'package:baseet/features/audit/domain/usecases/get_audit_entries_usecase.dart';
import 'package:baseet/features/audit/presentation/cubits/audit_cubit.dart';

void initAuditLocator(GetIt sl) {
  // السجل نفسه: بيتكتب من جوه معاملات العمليات التانية.
  sl.registerLazySingleton(() => AuditRecorder(sl(), sl()));
  sl.registerLazySingleton(() => AuditLocalDataSource(sl()));
  sl.registerLazySingleton<AuditRepository>(() => AuditRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetAuditEntriesUseCase(sl()));
  sl.registerFactory(() => AuditCubit(sl()));
}
