/// إشعار واحد جوه التطبيق: حاجة الكاشير لازم ياخد باله منها
/// (منتج قرب يخلص، عميل عليه فلوس، ملخص مبيعات اليوم).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.severity,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String kind;
  final String title;
  final String body;

  /// info / warning / danger — بتحدد لون الإشعار في القائمة.
  final String severity;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  AppNotification markedRead(DateTime at) => AppNotification(
        id: id,
        kind: kind,
        title: title,
        body: body,
        severity: severity,
        createdAt: createdAt,
        readAt: at,
      );
}
