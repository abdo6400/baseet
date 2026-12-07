import 'package:shared_preferences/shared_preferences.dart';

/// عنوان الطابعة الحرارية (شبكة) محفوظ مع التطبيق.
/// أغلب طابعات الإيصالات بتسمع على بورت 9100.
class PrinterSettings {
  const PrinterSettings._();

  static const String hostKey = 'printer_host';
  static const String portKey = 'printer_port';
  static const int defaultPort = 9100;

  static Future<(String host, int port)> load() async {
    final prefs = await SharedPreferences.getInstance();
    final host = prefs.getString(hostKey) ?? '';
    final port = prefs.getInt(portKey) ?? defaultPort;
    return (host, port);
  }

  static Future<void> save({required String host, required int port}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(hostKey, host.trim());
    await prefs.setInt(portKey, port);
  }
}
