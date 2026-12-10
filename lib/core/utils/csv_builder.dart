/// بناء ملف CSV بسيط يتفتح في إكسل بالعربي من غير ما يتلخبط.
///
/// - بادئة BOM عشان إكسل يقرا الملف UTF-8 ويظهر العربي صح.
/// - سطر جديد CRLF زي ما إكسل متوقع.
/// - أي خانة فيها فاصلة أو سطر جديد أو علامة تنصيص بتتحط بين علامتي تنصيص،
///   والعلامات اللي جواها بتتضاعف.
class CsvBuilder {
  const CsvBuilder._();

  static const String byteOrderMark = '\uFEFF';

  static String cell(Object? value) {
    final text = value == null ? '' : '$value';
    final needsQuotes =
        text.contains(',') ||
        text.contains('"') ||
        text.contains('\n') ||
        text.contains('\r');
    if (!needsQuotes) return text;
    return '"${text.replaceAll('"', '""')}"';
  }

  static String row(List<Object?> values) => values.map(cell).join(',');

  /// جدول كامل: أول سطر عناوين الأعمدة، وبعده السطور.
  static String table(List<String> headers, List<List<Object?>> rows) {
    final buffer = StringBuffer(byteOrderMark)
      ..write(row(headers))
      ..write('\r\n');
    for (final line in rows) {
      buffer
        ..write(row(line))
        ..write('\r\n');
    }
    return buffer.toString();
  }

  /// رقم للتصدير: من غير فواصل آلاف، وبالنقطة العشرية، عشان إكسل يقراه رقم.
  static String number(num value) => value.toStringAsFixed(2);
}
