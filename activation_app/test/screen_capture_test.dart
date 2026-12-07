import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet_activation/main.dart';
import 'package:baseet_activation/src/key_vault.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class MemoryVault implements KeyVault {
  MemoryVault([this.seed]);

  String? seed;

  @override
  Future<String?> readSeed() async => seed;

  @override
  Future<void> writeSeed(String seedBase32) async => seed = seedBase32;
}

/// مفتاح معروف عشان اللقطات تبقى ثابتة.
const String knownSeed = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';

/// مكان اللقطات: متغير البيئة لو متظبط، وإلا مجلد مؤقت.
/// الـ CI مالوش /downloads، فبنكتب في مكان متاح دايمًا.
String get _captureDir =>
    Platform.environment['ACTIVATION_CAPTURE_DIR'] ??
    '${Directory.systemTemp.path}/activation_shots';

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    final file = File('$_captureDir/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('IBM Plex Sans Arabic');
    for (final name in const ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        rootBundle.load('assets/fonts/IBMPlexSansArabic-$name.ttf'),
      );
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  /// بنستنى بالـpump مش pumpAndSettle، لأن شاشة التحميل فيها سبينر
  /// مالوش آخر فـpumpAndSettle بيستنى للأبد.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<GlobalKey> pumpApp(WidgetTester tester, KeyVault vault) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ActivationApp(vault: vault),
      ),
    );
    await settle(tester);
    return key;
  }

  testWidgets('first run shows the public key', (tester) async {
    final vault = MemoryVault();
    final key = await pumpApp(tester, vault);
    await capture(tester, key, 'activation_1_first_run');
  });

  testWidgets('ready and empty', (tester) async {
    final key = await pumpApp(tester, MemoryVault(knownSeed));
    await capture(tester, key, 'activation_2_ready');
  });

  testWidgets('wrong device code shows a plain message', (tester) async {
    final key = await pumpApp(tester, MemoryVault(knownSeed));
    await tester.enterText(
      find.byType(EditableText, skipOffstage: false),
      'ABCD12',
    );
    await tester.pump();
    await tester.tap(find.text('اعمل كود التفعيل', skipOffstage: false));
    await settle(tester);
    await capture(tester, key, 'activation_3_error');
  });

  testWidgets('a code is generated and shown', (tester) async {
    final key = await pumpApp(tester, MemoryVault(knownSeed));
    await tester.enterText(
      find.byType(EditableText, skipOffstage: false),
      'ABCD1234',
    );
    await tester.pump();
    await tester.tap(find.text('اعمل كود التفعيل', skipOffstage: false));
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    await capture(tester, key, 'activation_4_result');
  });

  testWidgets('public key sheet', (tester) async {
    final key = await pumpApp(tester, MemoryVault(knownSeed));
    await tester.tap(find.text('المفتاح العام', skipOffstage: false));
    await settle(tester);
    await capture(tester, key, 'activation_5_public_key');
  });
}
