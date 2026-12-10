import 'package:shared_preferences/shared_preferences.dart';

/// أزرار الفلوس السريعة في شاشة الدفع: الكاشير بيدوس على الفئة اللي
/// العميل مدّها، والباقي بيتحسب لوحده.
///
/// القيم الافتراضية هي الفئات اللي طلبها صاحب المحل، وصاحب المحل يقدر
/// يغيّرها من الإعدادات لو فئات السوق عنده مختلفة.
class QuickCashSettings {
  const QuickCashSettings._();

  static const String key = 'quick_cash_amounts';
  static const List<double> defaults = [50, 100, 200, 500];

  static Future<List<double>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return parse(prefs.getString(key));
  }

  static Future<void> save(List<double> values) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, encode(values));
  }

  static List<double> parse(String? stored) {
    if (stored == null || stored.trim().isEmpty) return List.of(defaults);
    final values = <double>[];
    for (final part in stored.split(',')) {
      final value = double.tryParse(part.trim());
      if (value != null && value > 0 && value <= 1000000) {
        values.add(value);
      }
    }
    values.sort();
    return values.isEmpty ? List.of(defaults) : values;
  }

  static String encode(List<double> values) {
    final clean = values.where((v) => v > 0 && v <= 1000000).toList()..sort();
    return clean
        .map(
          (v) => v == v.roundToDouble()
              ? v.toStringAsFixed(0)
              : v.toStringAsFixed(2),
        )
        .join(',');
  }
}
