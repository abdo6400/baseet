import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/arabic_digits.dart';

abstract class Money {
  static int cents(double value) => (value * 100).round();
  static double round(double value) => cents(value) / 100;
}

/// صيغة الفلوس واحدة في البرنامج كله: الرقم وبعده العملة.
extension MoneyDisplay on num {
  /// الرقم وبعده العملة، محصورين بين علامتي عزل (LRI/PDI) عشان
  /// الترتيب يفضل واحد في الجدول وفي الحوار مهما كان النص حواليهم.
  /// الأرقام عربية-هندية، وبفاصلة آلاف، وكسر رقمين دايمًا.
  String get money =>
      '\u2066${_arabicAmount(this)} ${'pos_currency'.lang}\u2069';

  /// السعر على الكروت والشبكة: من غير «٫٠٠» لما السعر يبقى صحيح،
  /// والكسر بيظهر بس لما يكون فيه كسر فعلاً.
  String get price {
    final value = Money.round(toDouble());
    final text = value == value.roundToDouble()
        ? _arabicAmount(value).replaceFirst(RegExp(r'[.٫][٠-٩]+$'), '')
        : _arabicAmount(value);
    return '\u2066$text ${'pos_currency'.lang}\u2069';
  }
}

/// الرقم بصيغة الفلوس من غير العملة (١٢٬٤٨٠٫٥٠).
String arabicAmount(num value) => _arabicAmount(value);

/// 12480.5 -> ١٢٬٤٨٠٫٥٠
String _arabicAmount(num value) {
  final fixed = value.toStringAsFixed(2);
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
  // الأرقام عربية-هندية، والفاصلة الألفية «,» والنقطة العشرية «.» عاديين:
  // علامات «٬» و«٫» العربية مش موجودة في كل خطوط العرض، وبتطلع مربعات
  // أو بتتقري كأنها فاصلة. الصيغة دي واضحة في كل الشاشات وفي الطباعة.
  return toArabicDigits('$sign$grouped.${fixed.substring(dot + 1)}')
      .replaceAll(arabicThousands, ',')
      .replaceAll(arabicDecimal, '.');
}

/// رقم من غير عملة، للأعداد اللي مش فلوس.
String arabicNumber(Object value) => toArabicDigits('$value');

const List<String> _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// التاريخ زي ما بنكتبه: سنة/شهر/يوم، من غير وقت.
String formatDate(DateTime value) {
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return toArabicDigits('${d.year}/${two(d.month)}/${two(d.day)}');
}

/// التاريخ بالحروف: «الأحد ٧ ديسمبر ٢٠٢٦».
String formatArabicDate(DateTime value) {
  final d = value.toLocal();
  return '${_weekdays[d.weekday - 1]} ${toArabicDigits('${d.day}')} '
      '${_months[d.month - 1]} ${toArabicDigits('${d.year}')}';
}

/// الوقت بنظام ١٢ ساعة: «٥:٤٢ م».
String formatArabicTime(DateTime value) {
  final d = value.toLocal();
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final suffix = d.hour < 12 ? 'ص' : 'م';
  // عزل الاتجاه عشان الأرقام والنقطتين ما يتقلبوش جوه نص عربي.
  return '\u2066${toArabicDigits('$hour:$minute')}\u2069 $suffix';
}
