import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/features/notifications/presentation/cubits/notifications_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// بيفتح الرئيسية (وفيها جرس الإشعارات بعدد غير المقروء)، وبعدين صفحة
/// الإشعارات اللي بتتولّد من بيانات المحل الحقيقية.
Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  final dir = Platform.environment['BASEET_CAPTURE_DIR'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    await Directory(dir).create(recursive: true);
    await File('$dir/$name.png').writeAsBytes(bytes);
    image.dispose();
  });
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

  tearDownAll(() async => sl.reset());

  testWidgets('notifications show on the home bell and in the list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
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
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1200)),
    );
    await settle(tester);

    // نفس الـ cubit اللي الشاشة شايفاه (مش نسخة تانية من اللوكيتور)
    final cubit = BlocProvider.of<NotificationsCubit>(
      tester.element(find.byType(Scaffold).first),
    );
    await tester.runAsync(cubit.load);
    await settle(tester);
    // ignore: avoid_print
    print(
      'NOTIFICATIONS: ${cubit.state.items.length} items, '
      '${cubit.state.unreadCount} unread',
    );
    expect(cubit.state.items, isNotEmpty, reason: 'مفيش إشعارات اتولّدت');

    await capture(tester, boundary, 'home-with-bell-1280');

    await tester.tap(find.byTooltip('الإشعارات'));
    await settle(tester);
    expect(find.text('الإشعارات'), findsWidgets);
    await capture(tester, boundary, 'notifications-1280');

    await tester.tap(find.text('تعليم الكل كمقروء'));
    await settle(tester, rounds: 10);
    expect(cubit.state.unreadCount, 0);
    await capture(tester, boundary, 'notifications-read-1280');

    // نستنى شغل قاعدة البيانات اللي شغال في الخلفية يخلص: لو التست قفل
    // والاستعلام لسه مستني القفل، بيفضل مؤقت مفتوح والتست بيفشل.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump();
  });
}
