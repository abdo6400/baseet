import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';

import '../../domain/entities/notifications_refresh.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_local_datasource.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  final NotificationsLocalDataSource source;
  NotificationsRepositoryImpl(this.source);

  @override
  Future<Either<Failure, NotificationsRefresh>> refresh() =>
      repositoryCall(source.refresh);

  @override
  Future<Either<Failure, void>> markRead(String id) =>
      repositoryCall(() => source.markRead(id));

  @override
  Future<Either<Failure, void>> markAllRead() =>
      repositoryCall(source.markAllRead);
}
