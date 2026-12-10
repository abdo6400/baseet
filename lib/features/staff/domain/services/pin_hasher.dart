import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// الأرقام السرية بتتخزن hash مع ملح خاص بكل موظف، مش نص صريح.
///
/// الرقم السري ده قفل تشغيلي (مين بيبيع على الجهاز)، مش كلمة مرور حساب،
/// بس برضه مش منطقي يتخزن مقروء في قاعدة البيانات.
class PinHasher {
  const PinHasher._();

  static final Random _random = Random.secure();

  static bool isValidPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

  static String newSalt() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static Future<String> hash(String pin, String salt) async {
    final digest = await Sha256().hash(utf8.encode('$salt:$pin'));
    return digest.bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static Future<bool> matches({
    required String pin,
    required String salt,
    required String hashValue,
  }) async {
    final computed = await hash(pin, salt);
    // مقارنة بزمن ثابت، عشان الفرق ما يبانش من سرعة الرد.
    if (computed.length != hashValue.length) return false;
    var diff = 0;
    for (var i = 0; i < computed.length; i++) {
      diff |= computed.codeUnitAt(i) ^ hashValue.codeUnitAt(i);
    }
    return diff == 0;
  }
}
