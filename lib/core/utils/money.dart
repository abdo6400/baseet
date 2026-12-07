import 'package:baseet/core/extensions/translation_extension.dart';

abstract class Money {
  static int cents(double value) => (value * 100).round();
  static double round(double value) => cents(value) / 100;
}

/// صيغة الفلوس واحدة في البرنامج كله: الرقم وبعده العملة.
extension MoneyDisplay on num {
  String get money => '${toStringAsFixed(2)} ${'pos_currency'.lang}';
}

/// التاريخ زي ما بنكتبه: سنة/شهر/يوم، من غير وقت.
String formatDate(DateTime value) {
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}/${two(d.month)}/${two(d.day)}';
}
