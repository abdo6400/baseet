import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/features/business/data/datasources/business_local_datasource.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// بيمشي زي المستخدم: يفتح المبيعات السابقة، يدوس على فاتورة، تفتح
/// معاينة الطباعة، وبعدين يدوس «طباعة حرارية» وطابعة حقيقية (سيرفر TCP)
/// تستقبل البايتات.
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

  testWidgets('invoice list opens the print preview and prints', (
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

    // بيانات المحل اللي بتظهر في الفاتورة (اسم، تليفون، عنوان).
    await tester.runAsync(() async {
      await sl<BusinessLocalDataSource>().saveStoreInfo(
        name: 'بقالة البركة والخير',
        phone: '01012345678',
        address: 'شارع الهرم، الجيزة',
      );
      // نفس الـ cubit اللي الشاشة شايفاه (المزوّد factory، مش singleton)
      await BlocProvider.of<BusinessCubit>(
        tester.element(find.byType(Scaffold).first),
      ).load();
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);

    await tester.runAsync(() async {
      sl<AppRouter>().router.go('/pos/sales');
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await settle(tester);
    await capture(tester, boundary, 'sales-invoices-1280');

    // أول فاتورة في الجدول
    final invoice = find.textContaining('INV-').first;
    expect(find.textContaining('INV-'), findsWidgets);
    await tester.tap(invoice);
    await settle(tester);
    expect(find.text('معاينة الطباعة'), findsOneWidget);
    await capture(tester, boundary, 'sales-preview-1280');

    // طابعة حقيقية على اللوكال هوست، وبندوس زرار الطباعة الحرارية
    late ServerSocket server;
    final received = <int>[];
    await tester.runAsync(() async {
      server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((socket) {
        socket.listen(received.addAll, onDone: socket.destroy);
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('printer_host', '127.0.0.1');
      await prefs.setInt('printer_port', server.port);
    });

    final printButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'طباعة حرارية'),
    );
    await tester.runAsync(() async {
      printButton.onPressed!();
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await settle(tester);

    // ignore: avoid_print
    print('sales preview sent ${received.length} bytes');
    expect(received, isNotEmpty, reason: 'الطابعة ما استلمتش أي بايت');
    await capture(tester, boundary, 'sales-preview-sent-1280');
    await tester.runAsync(() => server.close());
  });
}
