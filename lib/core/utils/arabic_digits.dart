/// أرقام عربية-هندية: الشاشة كلها بتتكتب بالأرقام دي،
/// والفاصلة العربية ٬ والعشرية ٫.
const List<String> _arabicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

const String arabicThousands = '\u066C';
const String arabicDecimal = '\u066B';

/// بتحوّل أي نص فيه أرقام إنجليزي للأرقام العربية، والفاصلات معاها.
String toArabicDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final index = '0123456789'.indexOf(char);
    if (index >= 0) {
      buffer.write(_arabicDigits[index]);
    } else if (char == ',') {
      buffer.write(arabicThousands);
    } else if (char == '.') {
      buffer.write(arabicDecimal);
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}
