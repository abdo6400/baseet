import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// نفس صيغة كود التفعيل اللي في بسيط بالحرف:
/// base32(كود الجهاز ٨ حروف + توقيع Ed25519 على "baseet1|كود الجهاز").
///
/// الكود ده منسوخ من
/// lib/features/licensing/domain/services/activation_code.dart في بسيط،
/// عشان أي كود بيطلع من هنا يعدّي على نفس التحقق في البرنامج من غير أي
/// فرق. أي تغيير هنا لازم يتعمل في الاتنين مع بعض.

/// حروف Crockford: من غير I وL وO وU عشان محدش يغلط في النقل.
const String _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// طول كود الجهاز اللي بيتعرض للمحل.
const int deviceCodeLength = 8;

/// البادئة اللي بتتوقّع مع كود الجهاز، زي ما بسيط بيتحقق منها.
const String activationMessagePrefix = 'baseet1|';

String base32Encode(List<int> bytes) {
  final out = StringBuffer();
  var buffer = 0;
  var bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | (byte & 0xFF);
    bits += 8;
    while (bits >= 5) {
      out.write(_alphabet[(buffer >> (bits - 5)) & 0x1F]);
      bits -= 5;
    }
  }
  if (bits > 0) {
    out.write(_alphabet[(buffer << (5 - bits)) & 0x1F]);
  }
  return out.toString();
}

/// بيرجع null لو فيه حرف مش من الأبجدية.
List<int>? base32Decode(String text) {
  final out = <int>[];
  var buffer = 0;
  var bits = 0;
  for (final rune in text.toUpperCase().runes) {
    final char = String.fromCharCode(rune);
    final value = _alphabet.indexOf(char);
    if (value < 0) return null;
    buffer = (buffer << 5) | value;
    bits += 5;
    if (bits >= 8) {
      out.add((buffer >> (bits - 8)) & 0xFF);
      bits -= 8;
    }
  }
  return out;
}

/// اللي ممكن يكون غلط في كود الجهاز اللي اتكتب في الخانة.
enum DeviceCodeProblem {
  /// الخانة فاضية.
  empty,

  /// ناقص أو زيادة عن ٨ حروف.
  wrongLength,

  /// فيه حرف أو رقم مش من حروف الكود.
  badLetters,
}

/// كود الجهاز بعد ما نشيل الشرطات والمسافات ونكبّر الحروف.
class DeviceCodeInput {
  const DeviceCodeInput._(this.code, this.problem);

  factory DeviceCodeInput.parse(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').toUpperCase();
    if (cleaned.isEmpty) {
      return const DeviceCodeInput._('', DeviceCodeProblem.empty);
    }
    if (cleaned.length != deviceCodeLength) {
      return DeviceCodeInput._(cleaned, DeviceCodeProblem.wrongLength);
    }
    for (final rune in cleaned.runes) {
      if (!_alphabet.contains(String.fromCharCode(rune))) {
        return DeviceCodeInput._(cleaned, DeviceCodeProblem.badLetters);
      }
    }
    return DeviceCodeInput._(cleaned, null);
  }

  final String code;
  final DeviceCodeProblem? problem;

  bool get ok => problem == null;
}

/// بيوقّع كود الجهاز بالمفتاح السري اللي على الموبايل.
class ActivationSigner {
  const ActivationSigner(this._keyPair);

  final SimpleKeyPair _keyPair;

  Future<String> activationCodeFor(String deviceCode) async {
    final signature = await Ed25519().sign(
      utf8.encode('$activationMessagePrefix$deviceCode'),
      keyPair: _keyPair,
    );
    return base32Encode([...utf8.encode(deviceCode), ...signature.bytes]);
  }
}

/// بيقسّم الكود ٤ حروف وبينهم شرطة، زي ما بيتقرأ في الرسالة.
/// بسيط بيشيل الشرطات قبل ما يتحقق، فالنسخة دي والنسخة المتلزقة زي بعض.
String groupCode(String code) {
  final buffer = StringBuffer();
  for (var i = 0; i < code.length; i++) {
    if (i > 0 && i % 4 == 0) buffer.write('-');
    buffer.write(code[i]);
  }
  return buffer.toString();
}
