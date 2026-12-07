// أداة صاحب البرنامج: بتطلّع المفتاح مرة واحدة، وبتعمل أكواد تفعيل للأجهزة.
//
//   dart run tool/activation_tool.dart keygen
//   dart run tool/activation_tool.dart make --device ABCD1234
//
// المفتاح السري بيتكتب في tool/activation_private.key ومابيتعملوش commit
// (موجود في .gitignore). المفتاح العام بيتحط في
// lib/features/licensing/domain/services/activation_public_key.dart
import 'dart:convert';
import 'dart:io';

import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:cryptography/cryptography.dart';

const _privateKeyPath = 'tool/activation_private.key';

String _grouped(String text) {
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && i % 4 == 0) buffer.write('-');
    buffer.write(text[i]);
  }
  return buffer.toString();
}

Future<void> _keygen() async {
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPair();
  final seed = await keyPair.extractPrivateKeyBytes();
  final publicKey = await keyPair.extractPublicKey();
  final file = File(_privateKeyPath);
  await file.writeAsString(base32Encode(seed), flush: true);
  stdout.writeln(
      'المفتاح السري اتحفظ في $_privateKeyPath — احتفظ بيه بره GitHub.');
  stdout.writeln('حط السطر ده في activation_public_key.dart:');
  stdout.writeln();
  stdout.writeln("const String kActivationPublicKey =");
  stdout.writeln("    '${base32Encode(publicKey.bytes)}';");
}

Future<void> _make(List<String> args) async {
  final deviceIndex = args.indexOf('--device');
  if (deviceIndex < 0 || deviceIndex + 1 >= args.length) {
    stderr.writeln('محتاج كود الجهاز: --device ABCD1234');
    exitCode = 64;
    return;
  }
  final device = args[deviceIndex + 1]
      .replaceAll(RegExp(r'[^0-9A-Za-z]'), '')
      .toUpperCase();
  if (device.length != deviceCodeLength) {
    stderr.writeln('كود الجهاز لازم يكون $deviceCodeLength حرف/رقم.');
    exitCode = 64;
    return;
  }
  final keyFile = File(_privateKeyPath);
  if (!keyFile.existsSync()) {
    stderr.writeln('مفيش مفتاح سري. شغّل keygen الأول.');
    exitCode = 66;
    return;
  }
  final seed = base32Decode(keyFile.readAsStringSync().trim());
  if (seed == null) {
    stderr.writeln('ملف المفتاح السري مش مقروء.');
    exitCode = 65;
    return;
  }
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPairFromSeed(seed);
  final signature = await algorithm.sign(
    utf8.encode('baseet1|$device'),
    keyPair: keyPair,
  );
  final code = base32Encode([...utf8.encode(device), ...signature.bytes]);
  // تأكيد ذاتي: نفس التحقق اللي البرنامج بيعمله، قبل ما الكود يتطبع.
  final verifier = ActivationVerifier(
      base32Encode((await keyPair.extractPublicKey()).bytes));
  final check = await verifier.verify(rawCode: code, deviceCode: device);
  if (!check.ok) {
    stderr.writeln('الكود اللي اتولد ماعدّاش التحقق (${check.failure}).');
    exitCode = 70;
    return;
  }
  stdout.writeln('كود الجهاز: ${_grouped(device)}');
  stdout.writeln('كود التفعيل:');
  stdout.writeln(_grouped(code));
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stdout.writeln('keygen | make --device ABCD1234');
    return;
  }
  switch (args.first) {
    case 'keygen':
      await _keygen();
    case 'make':
      await _make(args);
    default:
      stderr.writeln('أمر غير معروف: ${args.first}');
      exitCode = 64;
  }
}
