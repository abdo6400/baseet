/// المكان اللي بنحفظ فيه حالة التفعيل.
///
/// المجال بيعرف العمليات بس، ومش عارف إن التخزين في قاعدة البيانات.
abstract class LicenseStore {
  static const deviceIdKey = 'license_device_id';
  static const codeKey = 'license_code';
  static const activatedAtKey = 'license_activated_at';
  static const trialStartKey = 'license_trial_started_at';

  /// المفاتيح دي مابتتنقلش مع النسخة الاحتياطية: التفعيل لكل جهاز لوحده.
  static const keys = [deviceIdKey, codeKey, activatedAtKey, trialStartKey];

  Future<String?> read(String key);
  Future<void> write(String key, String value);

  /// هوية الجهاز، بتتولد مرة واحدة وتفضل ثابتة.
  Future<String> deviceId();

  /// عدد الفواتير المسجلة على الجهاز.
  Future<int> invoiceCount();
}
