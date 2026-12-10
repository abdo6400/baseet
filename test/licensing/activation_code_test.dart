import 'dart:convert';

import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

/// التوقيع والتحقق من غير أي سيرفر: نفس اللي بيحصل في البرنامج بالظبط.
Future<(ActivationVerifier, Ed25519, KeyPair)> setup() async {
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPair();
  final publicKey = await keyPair.extractPublicKey();
  final verifier = ActivationVerifier(base32Encode(publicKey.bytes));
  return (verifier, algorithm, keyPair);
}

Future<String> codeFor(
  Ed25519 algorithm,
  KeyPair keyPair,
  String device,
) async {
  final signature = await algorithm.sign(
    utf8.encode('baseet1|$device'),
    keyPair: keyPair,
  );
  return base32Encode([...utf8.encode(device), ...signature.bytes]);
}

void main() {
  const device = 'A7K29QMX';

  test('كود سليم بيعدي على نفس الجهاز', () async {
    final (verifier, algorithm, keyPair) = await setup();
    final result = await verifier.verify(
      rawCode: await codeFor(algorithm, keyPair, device),
      deviceCode: device,
    );
    expect(result.ok, isTrue);
  });

  test('الكود اللي فيه شرطات ومسافات بيتقبل زي اللي من غيرها', () async {
    final (verifier, algorithm, keyPair) = await setup();
    final raw = await codeFor(algorithm, keyPair, device);
    final spaced = raw.split('').join(' ');
    final result = await verifier.verify(rawCode: spaced, deviceCode: device);
    expect(result.ok, isTrue);
  });

  test('كود جهاز تاني بيتعرف إنه لجهاز تاني', () async {
    final (verifier, algorithm, keyPair) = await setup();
    final result = await verifier.verify(
      rawCode: await codeFor(algorithm, keyPair, 'ZZZZ9999'),
      deviceCode: device,
    );
    expect(result.ok, isFalse);
    expect(result.failure, ActivationFailure.otherDevice);
  });

  test('كود متلاعب فيه بيترفض', () async {
    final (verifier, algorithm, keyPair) = await setup();
    final raw = await codeFor(algorithm, keyPair, device);
    // بنغيّر حرف في نص التوقيع نفسه لحرف تاني.
    final index = raw.length ~/ 2;
    final replacement = raw[index] == 'A' ? 'B' : 'A';
    final tampered = raw.replaceRange(index, index + 1, replacement);
    final result = await verifier.verify(rawCode: tampered, deviceCode: device);
    expect(result.ok, isFalse);
    expect(result.failure, ActivationFailure.notOurs);
  });

  test('كود ناقص بيقول إنه ناقص', () async {
    final (verifier, algorithm, keyPair) = await setup();
    final raw = await codeFor(algorithm, keyPair, device);
    final result = await verifier.verify(
      rawCode: raw.substring(0, 20),
      deviceCode: device,
    );
    expect(result.failure, ActivationFailure.incomplete);
  });

  test('خانة فاضية', () async {
    final (verifier, _, _) = await setup();
    final result = await verifier.verify(rawCode: '  ', deviceCode: device);
    expect(result.failure, ActivationFailure.empty);
  });

  test('المفتاح العام الغلط بيرفض الكود الصح', () async {
    final (_, algorithm, keyPair) = await setup();
    final other = await setup();
    final result = await other.$1.verify(
      rawCode: await codeFor(algorithm, keyPair, device),
      deviceCode: device,
    );
    expect(result.ok, isFalse);
    expect(result.failure, ActivationFailure.notOurs);
  });
}
