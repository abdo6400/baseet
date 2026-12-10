import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/notifications_refresh.dart';
import '../repositories/notifications_repository.dart';

class LoadNotificationsUseCase extends NoParamsUseCase<NotificationsRefresh> {
  final NotificationsRepository repository;
  LoadNotificationsUseCase(this.repository);
  @override
  Future<Either<Failure, NotificationsRefresh>> call() => repository.refresh();
}

class NotificationIdParams extends Equatable {
  final String id;
  const NotificationIdParams(this.id);
  @override
  List<Object?> get props => [id];
}

class MarkNotificationReadUseCase
    extends ParamsUseCase<void, NotificationIdParams> {
  final NotificationsRepository repository;
  MarkNotificationReadUseCase(this.repository);
  @override
  Future<Either<Failure, void>> call(NotificationIdParams params) =>
      repository.markRead(params.id);
}

class MarkAllNotificationsReadUseCase extends NoParamsUseCase<void> {
  final NotificationsRepository repository;
  MarkAllNotificationsReadUseCase(this.repository);
  @override
  Future<Either<Failure, void>> call() => repository.markAllRead();
}
