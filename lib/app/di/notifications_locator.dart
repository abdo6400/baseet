import 'package:get_it/get_it.dart';
import 'package:baseet/core/services/system_notifications.dart';
import 'package:baseet/features/notifications/data/datasources/notifications_local_datasource.dart';
import 'package:baseet/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:baseet/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:baseet/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:baseet/features/notifications/presentation/cubits/notifications_cubit.dart';

void initNotificationsLocator(GetIt sl) {
  // إشعارات النظام (أندرويد + ويندوز) بتتسجّل مرة واحدة هنا.
  sl.registerLazySingleton<SystemNotifications>(createSystemNotifications);
  sl.registerLazySingleton(() => NotificationsLocalDataSource(sl(), sl()));
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => LoadNotificationsUseCase(sl()));
  sl.registerLazySingleton(() => MarkNotificationReadUseCase(sl()));
  sl.registerLazySingleton(() => MarkAllNotificationsReadUseCase(sl()));
  sl.registerFactory(() => NotificationsCubit(sl(), sl(), sl(), sl()));
}
