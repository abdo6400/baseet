import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/core/common/widgets/layout/app_rail.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// لقطة لحالات الشريط الجانبي على ويندوز: صف عليه هوفر الماوس،
/// وصف تاني عليه تركيز الكيبورد. دي الحالات اللي الصورة المرجعية
/// مش بتوريها.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final tempDir = Directory.systemTemp.createTempSync('baseet_test').path;
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => tempDir);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await initLocator();
    final loader = FontLoader('IBM Plex Sans Arabic');
    for (final path in const [
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
    ]) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  tearDownAll(() async {
    await sl.reset();
  });

  testWidgets('rail states at 1280px', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundary = GlobalKey();
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: const Locale('ar'),
        fallbackLocale: const Locale('ar'),
        path: 'assets/translations',
        child: RepaintBoundary(key: boundary, child: const BaseetApp()),
      ),
    );
    await settle(tester);

    await tester.runAsync(() async {
      sl<AppRouter>().router.go('/home');
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await settle(tester);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await settle(tester);
    }

    expect(find.byType(AppRail), findsOneWidget);

    // هوفر الماوس على «المنتجات».
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('المنتجات')));
    await settle(tester);

    // تركيز الكيبورد على أول صف في الشريط.
    // ترتيب الـTab بيبدأ من الشريط (ده اللي بنقيسه هنا)، وبعدين باقي الصفحة.
    final order = FocusManager.instance.rootScope.traversalDescendants
        .map((n) => n.debugLabel ?? '')
        .where((label) => label.startsWith('app-rail-'))
        .toList();
    expect(order.take(8), [for (var i = 0; i < 8; i++) 'app-rail-$i']);

    // نبدأ من غير تركيز، وبعدين Tab واحدة بتروح لأول صف في الشريط.
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await settle(tester);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'app-rail-0');

    final capture = Platform.environment['BASEET_CAPTURE_DIR'];
    if (capture != null) {
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        await Directory(capture).create(recursive: true);
        await File('$capture/rail-states-1280.png').writeAsBytes(bytes);
        image.dispose();
      });
    }
    expect(tester.takeException(), isNull);
  });
}
