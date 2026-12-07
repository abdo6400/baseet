import 'dart:convert';

import 'package:baseet_activation/src/activation_code.dart';
import 'package:baseet_activation/src/key_vault.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryVault implements KeyVault {
  MemoryVault([this.seed]);

  String? seed;

  @override
  Future<String?> readSeed() async => seed;

  @override
  Future<void> writeSeed(String seedBase32) async => seed = seedBase32;
}

/// نفس التحقق اللي بسيط بيعمله، مكتوب هنا مستقل عن الكود اللي بيوقّع،
/// عشان التست ميكونش بيثبت نفسه بنفسه.
Future<bool> verifies({
  required String rawCode,
  required String deviceCode,
  required String publicKeyBase32,
}) async {
  final cleaned = rawCode.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').toUpperCase();
  final bytes = base32Decode(cleaned);
  if (bytes == null || bytes.length != deviceCodeLength + 64) return false;
  final payload = utf8.decode(bytes.sublist(0, deviceCodeLength));
  final signature = Signature(
    bytes.sublist(deviceCodeLength),
    publicKey: SimplePublicKey(
      base32Decode(publicKeyBase32)!,
      type: KeyPairType.ed25519,
    ),
  );
  final ok = await Ed25519().verify(
    utf8.encode('baseet1|$payload'),
    signature: signature,
  );
  return ok && payload == deviceCode;
}

void main() {
  group('قراءة كود الجهاز', () {
    test('بينضّف الشرطات والمسافات والكبير والصغير', () {
      final input = DeviceCodeInput.parse(' abcd-1234 ');
      expect(input.ok, isTrue);
      expect(input.code, 'ABCD1234');
    });

    test('فاضي', () {
      expect(DeviceCodeInput.parse('   ').problem, DeviceCodeProblem.empty);
    });

    test('ناقص', () {
      expect(
        DeviceCodeInput.parse('ABCD123').problem,
        DeviceCodeProblem.wrongLength,
      );
      expect(
        DeviceCodeInput.parse('ABCD12345').problem,
        DeviceCodeProblem.wrongLength,
      );
    });

    test('حرف مش من حروف الكود', () {
      // O وI وL وU مش من حروف Crockford.
      for (final bad in ['ABCD123O', 'ABCD123I', 'ABCD123L', 'ABCD123U']) {
        expect(
          DeviceCodeInput.parse(bad).problem,
          DeviceCodeProblem.badLetters,
          reason: bad,
        );
      }
    });
  });

  group('التوقيع', () {
    test('الكود اللي بيطلع بيتحقق منه بنفس قواعد بسيط', () async {
      final keyPair = await Ed25519().newKeyPair();
      final publicKey = await SigningKey.publicKeyBase32(keyPair);
      final signer = ActivationSigner(keyPair);

      for (final device in ['ABCD1234', '00000000', 'ZZZZ9999', '7X4K9Q2M']) {
        final code = await signer.activationCodeFor(device);
        expect(
          await verifies(
            rawCode: code,
            deviceCode: device,
            publicKeyBase32: publicKey,
          ),
          isTrue,
          reason: device,
        );
        // والشرطات اللي بتتحط للقراءة مش بتغيّر حاجة.
        expect(
          await verifies(
            rawCode: groupCode(code),
            deviceCode: device,
            publicKeyBase32: publicKey,
          ),
          isTrue,
          reason: device,
        );
      }
    });

    test('كود جهاز تاني مش بيتحقق', () async {
      final keyPair = await Ed25519().newKeyPair();
      final publicKey = await SigningKey.publicKeyBase32(keyPair);
      final code = await ActivationSigner(keyPair)
          .activationCodeFor('ABCD1234');
      expect(
        await verifies(
          rawCode: code,
          deviceCode: 'ZZZZ9999',
          publicKeyBase32: publicKey,
        ),
        isFalse,
      );
    });

    test('مفتاح تاني مش بيتحقق', () async {
      final keyPair = await Ed25519().newKeyPair();
      final otherKey = await Ed25519().newKeyPair();
      final otherPublic = await SigningKey.publicKeyBase32(otherKey);
      final code = await ActivationSigner(keyPair)
          .activationCodeFor('ABCD1234');
      expect(
        await verifies(
          rawCode: code,
          deviceCode: 'ABCD1234',
          publicKeyBase32: otherPublic,
        ),
        isFalse,
      );
    });

    test('الطول: ٨ حروف جهاز + ٦٤ بايت توقيع = ١١٦ حرف', () async {
      final keyPair = await Ed25519().newKeyPair();
      final code = await ActivationSigner(keyPair)
          .activationCodeFor('ABCD1234');
      expect(code.length, 116);
      expect(groupCode(code).length, 144);
    });
  });

  group('المفتاح على الموبايل', () {
    test('أول مرة بيولّد ويحفظ، وتاني مرة بيرجع نفس المفتاح', () async {
      final vault = MemoryVault();
      final first = await SigningKey.loadOrCreate(vault);
      expect(first.created, isTrue);
      expect(vault.seed, isNotNull);
      final firstPublic = await SigningKey.publicKeyBase32(first.keyPair);

      final second = await SigningKey.loadOrCreate(vault);
      expect(second.created, isFalse);
      expect(await SigningKey.publicKeyBase32(second.keyPair), firstPublic);

      // ونفس الكود بيتطلع من نفس المفتاح.
      final a = await ActivationSigner(first.keyPair)
          .activationCodeFor('ABCD1234');
      final b = await ActivationSigner(second.keyPair)
          .activationCodeFor('ABCD1234');
      expect(a, b);
    });

    test('مفتاح محفوظ تالف بيقول إنه تالف بدل ما يولّد واحد جديد', () async {
      final vault = MemoryVault('مش-مفتاح');
      expect(
        () => SigningKey.loadOrCreate(vault),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
