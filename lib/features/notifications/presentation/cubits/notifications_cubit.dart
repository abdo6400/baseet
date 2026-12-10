import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/services/system_notifications.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/usecases/notifications_usecases.dart';

class NotificationsState {
  final List<AppNotification> items;
  final bool loading;
  final String? error;

  const NotificationsState({
    this.items = const [],
    this.loading = false,
    this.error,
  });

  int get unreadCount => items.where((item) => item.isUnread).length;
}

class NotificationsCubit extends Cubit<NotificationsState> {
  final LoadNotificationsUseCase loadNotifications;
  final MarkNotificationReadUseCase markRead;
  final MarkAllNotificationsReadUseCase markAllRead;
  final SystemNotifications systemNotifications;

  NotificationsCubit(
    this.loadNotifications,
    this.markRead,
    this.markAllRead,
    this.systemNotifications,
  ) : super(const NotificationsState());

  Future<void> load() async {
    emit(NotificationsState(items: state.items, loading: true));
    final result = await loadNotifications();
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async =>
          emit(NotificationsState(items: state.items, error: failure.message)),
      (refresh) async {
        emit(NotificationsState(items: refresh.items));
        // الجديد بس بيطلع على نظام التشغيل، مرة واحدة لكل تنبيه،
        // وبنفس الكلام اللي في الجرس بالظبط.
        for (final item in refresh.created) {
          await systemNotifications.show(
            SystemAlert(
              id: item.id,
              title: item.title,
              body: item.body,
              severity: item.severity,
            ),
          );
        }
      },
    );
  }

  /// بنعلّم مقروء على الشاشة على طول، وبعدين بنحفظ في قاعدة البيانات،
  /// عشان الضغط يحس إنه اتنفذ فورًا.
  Future<void> markAsRead(String id) async {
    _emitRead({id});
    await markRead(NotificationIdParams(id));
  }

  Future<void> markEverythingRead() async {
    _emitRead(null);
    await markAllRead();
  }

  void _emitRead(Set<String>? ids) {
    if (isClosed) return;
    final now = DateTime.now();
    emit(
      NotificationsState(
        items: [
          for (final item in state.items)
            if (item.isUnread && (ids == null || ids.contains(item.id)))
              item.markedRead(now)
            else
              item,
        ],
      ),
    );
  }
}
