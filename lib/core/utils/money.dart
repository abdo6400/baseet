import 'package:baseet/core/extensions/translation_extension.dart';

abstract class Money {
  static int cents(double value) => (value * 100).round();
  static double round(double value) => cents(value) / 100;
}

/// صيغة الفلوس واحدة في البرنامج كله: الرقم وبعده العملة.
extension MoneyDisplay on num {
  /// الرقم وبعده العملة، محصورين بين علامتي عزل (LRI/PDI) عشان
  /// الترتيب يفضل واحد في الجدول وفي الحوار مهما كان النص حواليهم.
  String get money =>
      '\u2066${toStringAsFixed(2)} ${'pos_currency'.lang}\u2069';
}

/// التاريخ زي ما بنكتبه: سنة/شهر/يوم، من غير وقت.
String formatDate(DateTime value) {
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}/${two(d.month)}/${two(d.day)}';
}
