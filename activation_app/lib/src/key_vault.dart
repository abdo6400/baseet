import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'activation_code.dart';

/// مكان تخزين المفتاح السري على الموبايل: متجر مشفّر بيفتح بمفتاح
/// الأندرويد (Keystore). الواجهة صغيرة عشان التستات تحط مفتاح معروف.
abstract class KeyVault {
  Future<String?> readSeed();

  Future<void> writeSeed(String seedBase32);
}

class SecureKeyVault implements KeyVault {
  SecureKeyVault({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String seedKey = 'baseet_activation_seed_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readSeed() => _storage.read(key: seedKey);

  @override
  Future<void> writeSeed(String seedBase32) =>
      _storage.write(key: seedKey, value: seedBase32);
}

/// أول مرة: بيولّد المفتاح ويحفظ السر. بعد كده: بيقرا نفس المفتاح.
abstract class SigningKey {
  /// بيرجع المفتاح، و`created` بتقول إنه اتولد دلوقتي (أول تشغيل).
  static Future<({SimpleKeyPair keyPair, bool created})> loadOrCreate(
    KeyVault vault,
  ) async {
    final stored = await vault.readSeed();
    if (stored != null && stored.trim().isNotEmpty) {
      final seed = base32Decode(stored.trim());
      if (seed == null || seed.length != 32) {
        throw const FormatException('المفتاح المحفوظ مش مقروء');
      }
      final keyPair = await Ed25519().newKeyPairFromSeed(seed);
      return (keyPair: keyPair, created: false);
    }
    final keyPair = await Ed25519().newKeyPair();
    final seed = await keyPair.extractPrivateKeyBytes();
    await vault.writeSeed(base32Encode(seed));
    return (keyPair: keyPair, created: true);
  }

  static Future<String> publicKeyBase32(SimpleKeyPair keyPair) async {
    final publicKey = await keyPair.extractPublicKey();
    return base32Encode(publicKey.bytes);
  }
}
