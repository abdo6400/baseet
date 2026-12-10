import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';

import '../entities/notifications_refresh.dart';

abstract class NotificationsRepository {
  /// بيولّد الإشعارات الناقصة من بيانات المحل ويرجع القائمة والجديد.
  Future<Either<Failure, NotificationsRefresh>> refresh();
  Future<Either<Failure, void>> markRead(String id);
  Future<Either<Failure, void>> markAllRead();
}
