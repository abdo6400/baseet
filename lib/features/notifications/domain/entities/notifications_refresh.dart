import 'app_notification.dart';

/// نتيجة تحديث الإشعارات: القائمة كلها اللي الجرس بيعرضها،
/// ومعاها الجديد بس — وده اللي بيطلع على نظام التشغيل.
class NotificationsRefresh {
  const NotificationsRefresh({required this.items, required this.created});

  /// كل الإشعارات (القديم والجديد)، الأحدث الأول.
  final List<AppNotification> items;

  /// الإشعارات اللي اتكتبت في التحديث ده لأول مرة (بعد خصم المكرر).
  final List<AppNotification> created;
}
