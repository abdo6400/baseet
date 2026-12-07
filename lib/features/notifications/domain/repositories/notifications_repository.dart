import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import '../entities/app_notification.dart';

abstract class NotificationsRepository {
  /// بيولّد الإشعارات الناقصة من بيانات المحل ويرجع القائمة.
  Future<Either<Failure, List<AppNotification>>> refresh();
  Future<Either<Failure, void>> markRead(String id);
  Future<Either<Failure, void>> markAllRead();
}
