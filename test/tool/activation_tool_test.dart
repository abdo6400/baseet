// أداة صاحب البرنامج بتتشغّل هنا كعملية حقيقية، عشان الرسايل وأكواد
// الخروج اللي بيشوفها هو بنفسه تتأكد، مش بس المنطق اللي جوّه.
import 'dart:io';

import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:flutter_test/flutter_test.dart';

String? _dart() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final bin = File('$root/bin/dart');
    if (bin.existsSync()) return bin.path;
  }
  for (final dir in (Platform.environment['PATH'] ?? '').split(':')) {
    final bin = File('$dir/dart');
    if (bin.existsSync()) return bin.path;
  }
  return null;
}

void main() {
  final dart = _dart();
  final toolPath = '${Directory.current.path}/tool/activation_tool.dart';
  late Directory work;

  setUp(() async {
    // مجلد فاضي لكل تست: المفتاح السري بيتكتب جوّه الـ tool بتاعه،
    // فمش بنلمس مفتاح الشغل الحقيقي.
    work = await Directory.systemTemp.createTemp('baseet-tool-');
    await Directory('${work.path}/tool').create();
  });

  tearDown(() async {
    await work.delete(recursive: true);
  });

  Future<ProcessResult> run(List<String> args) => Process.run(
      dart!,
      [
        'run',
        toolPath,
        ...args,
      ],
      workingDirectory: work.path);

  test('رسايل الأداة وأكواد الخروج مفهومة', () async {
    if (dart == null) {
      markTestSkipped('مفيش dart في البيئة');
      return;
    }

    final usage = await run([]);
    expect(usage.exitCode, 0);
    expect('${usage.stdout}', contains('keygen'));

    final unknown = await run(['bogus']);
    expect(unknown.exitCode, 64);
    expect('${unknown.stderr}', contains('أمر غير معروف'));

    final noDevice = await run(['make']);
    expect(noDevice.exitCode, 64);
    expect('${noDevice.stderr}', contains('--device'));

    final shortDevice = await run(['make', '--device', 'ABCD12']);
    expect(shortDevice.exitCode, 64);
    expect('${shortDevice.stderr}', contains('8'));

    final noKey = await run(['make', '--device', 'ABCD1234']);
    expect(noKey.exitCode, 66);
    expect('${noKey.stderr}', contains('keygen'));

    final brokenKey = File('${work.path}/tool/activation_private.key')
      ..writeAsStringSync('!!!مش-مفتاح!!!');
    final unreadable = await run(['make', '--device', 'ABCD1234']);
    expect(unreadable.exitCode, 65);
    expect('${unreadable.stderr}', contains('مش مقروء'));
    await brokenKey.delete();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('keygen بيطلّع مفتاح، و make بيطلّع كود البرنامج بيقبله', () async {
    if (dart == null) {
      markTestSkipped('مفيش dart في البيئة');
      return;
    }

    final keygen = await run(['keygen']);
    expect(keygen.exitCode, 0);
    final publicKey =
        RegExp(r'[0-9A-Z]{52}').firstMatch('${keygen.stdout}')?.group(0);
    expect(publicKey, isNotNull, reason: 'الأداة لازم تطبع المفتاح العام');
    expect(
      File('${work.path}/tool/activation_private.key').existsSync(),
      isTrue,
    );

    // كود الجهاز بيتكتب بحروف صغيرة وشرطات، والمفروض يتنضّف.
    final made = await run(['make', '--device', 'abcd-1234']);
    expect(made.exitCode, 0);
    expect('${made.stdout}', contains('ABCD-1234'));
    // الكود بيطلع مطبوع بشرطات كل ٤ حروف، فبناخد آخر سطر ونشيل الشرطات.
    final lines = '${made.stdout}'
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final code = lines.last.replaceAll(RegExp(r'[^0-9A-Za-z]'), '');
    expect(code.length, greaterThan(deviceCodeLength + 64));

    // نفس التحقق اللي جوه البرنامج، بالمفتاح العام اللي طبعته الأداة.
    final verifier = ActivationVerifier(publicKey!);
    final ok = await verifier.verify(rawCode: code, deviceCode: 'ABCD1234');
    expect(ok.ok, isTrue, reason: 'الكود اللي الأداة طلعته لازم يعدّي');
    final other = await verifier.verify(rawCode: code, deviceCode: 'ZZZZ9999');
    expect(other.failure, ActivationFailure.otherDevice);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
