import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// حروف Crockford: من غير I وL وO وU عشان محدش يغلط في النقل.
const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// طول كود الجهاز اللي بيتعرض للمحل.
const int deviceCodeLength = 8;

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

/// كود الجهاز اللي المحل بيبعته لصاحب البرنامج.
/// بيتبني من هوية الجهاز المخزنة ومن اسم الكمبيوتر، عشان نسخة
/// البيانات اللي تترجع على جهاز تاني مابتفعّلش الجهاز الجديد.
Future<String> deviceCodeOf({
  required String deviceId,
  required String hostname,
}) async {
  final digest = await Sha256().hash(utf8.encode('$deviceId|$hostname'));
  return base32Encode(digest.bytes).substring(0, deviceCodeLength);
}

enum ActivationFailure {
  /// مفيش كود في الخانة.
  empty,

  /// الكود ناقص أو فيه حروف مش من الأبجدية.
  incomplete,

  /// مش كود تفعيل بتاع بسيط.
  notOurs,

  /// كود سليم بس معمول لجهاز تاني.
  otherDevice,

  /// النسخة دي من البرنامج مابنهاش بمفتاح، فالتحقق مش ممكن.
  notConfigured,
}

class ActivationResult {
  const ActivationResult.success()
      : ok = true,
        failure = null;
  const ActivationResult.failed(this.failure) : ok = false;

  final bool ok;
  final ActivationFailure? failure;
}

/// بيتأكد من كود التفعيل من غير أي سيرفر: توقيع Ed25519 بالمفتاح العام
/// اللي جوه البرنامج، والمفتاح السري مع صاحب البرنامج بس.
class ActivationVerifier {
  const ActivationVerifier(this.publicKeyBase32);

  final String publicKeyBase32;

  String get _messagePrefix => 'baseet1|';

  Future<ActivationResult> verify({
    required String rawCode,
    required String deviceCode,
  }) async {
    final cleaned =
        rawCode.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').toUpperCase();
    if (cleaned.isEmpty) {
      return const ActivationResult.failed(ActivationFailure.empty);
    }
    final bytes = base32Decode(cleaned);
    if (bytes == null) {
      return const ActivationResult.failed(ActivationFailure.incomplete);
    }
    // كود الجهاز في الأول، وبعده التوقيع (٦٤ بايت).
    if (bytes.length < deviceCodeLength + 64) {
      return const ActivationResult.failed(ActivationFailure.incomplete);
    }
    final payload = utf8.decode(
      bytes.sublist(0, deviceCodeLength),
      allowMalformed: true,
    );
    final signatureBytes = bytes.sublist(deviceCodeLength);
    final keyBytes = base32Decode(publicKeyBase32.toUpperCase());
    if (keyBytes == null || keyBytes.length != 32) {
      return const ActivationResult.failed(ActivationFailure.notConfigured);
    }
    if (keyBytes.every((byte) => byte == 0)) {
      // مفتاح مش متظبط: بنقولها صريحة بدل ما نقول للمحل إن كوده غلط.
      return const ActivationResult.failed(ActivationFailure.notConfigured);
    }
    final algorithm = Ed25519();
    final signature = Signature(
      signatureBytes,
      publicKey: SimplePublicKey(keyBytes, type: KeyPairType.ed25519),
    );
    final valid = await algorithm.verify(
      utf8.encode('$_messagePrefix$payload'),
      signature: signature,
    );
    if (!valid) {
      return const ActivationResult.failed(ActivationFailure.notOurs);
    }
    if (payload != deviceCode) {
      return const ActivationResult.failed(ActivationFailure.otherDevice);
    }
    return const ActivationResult.success();
  }
}
