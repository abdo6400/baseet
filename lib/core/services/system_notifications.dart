import 'dart:io';

import 'local_system_notifications.dart';

/// تنبيه واحد بيطلع على نظام التشغيل (أندرويد أو ويندوز).
class SystemAlert {
  const SystemAlert({
    required this.id,
    required this.title,
    required this.body,
    required this.severity,
  });

  /// نفس رقم الإشعار اللي في الجرس، عشان الاتنين ما يختلفوش أبدًا.
  final String id;
  final String title;
  final String body;

  /// info / warning / danger — زي اللي في الجرس بالظبط.
  final String severity;
}

/// إشعارات النظام: نفس التنبيهات اللي الجرس بيعرضها، بس بره التطبيق.
abstract class SystemNotifications {
  /// بتسجّل التطبيق عند النظام وبتطلب الإذن. بتتنادى مرة عند التشغيل.
  Future<void> initialize();

  /// بتعرض تنبيه واحد على نظام التشغيل.
  Future<void> show(SystemAlert alert);
}

/// نسخة بتعمل نفسها من غير ما تعمل حاجة: للاختبارات وللأنظمة اللي مش مدعومة.
class NoSystemNotifications implements SystemNotifications {
  const NoSystemNotifications();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> show(SystemAlert alert) async {}
}

/// بنختار التنفيذ حسب النظام: أندرويد وويندوز ليهم إشعارات نظام،
/// وغيرهم (زي تشغيل التطبيق على لينكس وقت التطوير) بيبقى من غير حاجة.
SystemNotifications createSystemNotifications() {
  if (Platform.isAndroid || Platform.isWindows) {
    return LocalSystemNotifications();
  }
  return const NoSystemNotifications();
}
