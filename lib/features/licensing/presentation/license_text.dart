import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/money.dart';

/// صيغ العربي: مفرد، مثنى، جمع (٣-١٠)، وبعد كده مفرد منصوب.
/// المفاتيح كاملة جملة في ملف الترجمة، وهنا بس بنختار الصيغة.
String licensePlural(String base, int count) {
  final suffix = count == 1
      ? 'one'
      : count == 2
          ? 'two'
          : count <= 10
              ? 'few'
              : 'many';
  final key = '${base}_$suffix';
  return suffix == 'few' || suffix == 'many'
      ? key.trArgs(args: [arabicNumber(count)])
      : key.lang;
}
