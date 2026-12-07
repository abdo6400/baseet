import 'package:shared_preferences/shared_preferences.dart';

/// آخر مرة اتحفظت فيها نسخة احتياطية على ملف.
/// التطبيق بيفكّر صاحبه لو عدّى وقت طويل من غير نسخة، عشان الجهاز لو بوظ
/// ميبقاش ده نهاية شغل المحل.
class BackupStamp {
  const BackupStamp._();

  static const String _key = 'last_backup_at';

  /// بعد كام يوم نعتبر النسخة قديمة.
  static const int dueAfterDays = 7;

  static Future<DateTime?> lastSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  static Future<void> markSaved([DateTime? at]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, (at ?? DateTime.now()).toIso8601String());
  }

  /// النسخة مستحقة لو مفيش نسخة خالص، أو عدّى عليها المدة.
  static bool due(DateTime? last, DateTime now) =>
      last == null || now.difference(last).inDays >= dueAfterDays;
}
