import 'package:baseet/core/extensions/translation_extension.dart';

abstract class Money {
  static int cents(double value) => (value * 100).round();
  static double round(double value) => cents(value) / 100;
}

/// صيغة الفلوس واحدة في البرنامج كله: الرقم وبعده العملة.
extension MoneyDisplay on num {
  /// الرقم وبعده العملة، محصورين بين علامتي عزل (LRI/PDI) عشان
  /// الترتيب يفضل واحد في الجدول وفي الحوار مهما كان النص حواليهم.
  String get money {
    // فاصلة الآلاف: 12,480.00 بدل 12480.00، والكسر دايمًا رقمين.
    final fixed = toStringAsFixed(2);
    final dot = fixed.indexOf('.');
    final whole = fixed.substring(0, dot);
    final negative = whole.startsWith('-');
    final digits = negative ? whole.substring(1) : whole;
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    final sign = negative ? '-' : '';
    return '\u2066$sign$grouped.${fixed.substring(dot + 1)} '
        '${'pos_currency'.lang}\u2069';
  }
}

/// التاريخ زي ما بنكتبه: سنة/شهر/يوم، من غير وقت.
String formatDate(DateTime value) {
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}/${two(d.month)}/${two(d.day)}';
}
