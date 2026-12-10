import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'system_notifications.dart';

/// التنفيذ الحقيقي: بيسجّل التطبيق عند النظام مرة واحدة،
/// وبعد كده كل تنبيه بيظهر كإشعار نظام (توست على ويندوز، نوتيفيكيشن على أندرويد).
class LocalSystemNotifications implements SystemNotifications {
  /// قناة أندرويد اللي التنبيهات بتطلع عليها.
  static const String channelId = 'baseet_alerts';
  static const String channelName = 'تنبيهات بسيط';

  /// نفس الـ AppUserModelId اللي في windows/runner، عشان ويندوز يعرف التطبيق.
  static const String appUserModelId = 'com.baseet.pos';
  static const String windowsGuid = '4c8b1d6a-93f2-4f5b-8e21-7a0c5d3b9f14';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  Future<void> initialize() async {
    if (_ready) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      windows: WindowsInitializationSettings(
        appName: 'بسيط',
        appUserModelId: appUserModelId,
        guid: windowsGuid,
      ),
    );
    await _plugin.initialize(settings: settings);

    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      // القناة لازم تتكريت قبل أول إشعار، واسمها بالعربي عشان يظهر في إعدادات الجهاز.
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: 'تنبيهات المخزون والمديونيات ومبيعات اليوم',
          importance: Importance.high,
        ),
      );
      // من أندرويد 13 الإشعار محتاج إذن من صاحب الجهاز.
      await android?.requestNotificationsPermission();
    }

    _ready = true;
  }

  @override
  Future<void> show(SystemAlert alert) async {
    await initialize();
    await _plugin.show(
      id: _numericId(alert.id),
      title: alert.title,
      body: alert.body,
      notificationDetails: NotificationDetails(
        android: const AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(
          subtitle: _severityLabel(alert.severity),
        ),
      ),
    );
  }

  /// النظام محتاج رقم، وإحنا معانا نص، فبنحوّل ثابت (نفس التنبيه = نفس الرقم
  /// فيتستبدل بدل ما يتكرر).
  static int _numericId(String id) {
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return hash;
  }

  static String _severityLabel(String severity) => switch (severity) {
    'danger' => 'خطر',
    'warning' => 'تنبيه',
    _ => 'معلومة',
  };
}
