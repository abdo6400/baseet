import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';
import 'package:baseet/features/printing/presentation/print_preview_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// بيفتح التطبيق الحقيقي، يفتح شاشة معاينة الطباعة بفاتورة فيها أصناف
/// عربية، ويصوّرها — عشان نتأكد إن الورقة اللي بتتعرض هي نفسها اللي بتتطبع.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

InvoiceDocument demoDocument() => InvoiceDocument(
      storeName: 'بقالة البركة',
      storePhone: '01012345678',
      storeAddress: 'شارع الهرم، الجيزة',
      invoiceNumber: 'INV-1042',
      createdAt: DateTime(2026, 12, 7, 13, 24),
      customerName: 'أحمد محمود',
      paymentLabel: 'آجل',
      lines: const [
        InvoiceLine(
            name: 'زيت عافية ١ لتر', quantity: 2, price: 92.5, total: 185),
        InvoiceLine(
            name: 'أرز مصري ٥ كيلو', quantity: 1, price: 145, total: 145),
        InvoiceLine(
            name: 'سكر ناعم ١ كيلو', quantity: 3, price: 38, total: 114),
        InvoiceLine(
            name: 'شاي العروسة ٢٥٠ جم', quantity: 2, price: 54, total: 108),
        InvoiceLine(
            name: 'لبن جهينة ١ لتر', quantity: 4, price: 41, total: 164),
      ],
      total: 716,
      paid: 400,
      remaining: 316,
    );

Future<void> capture(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
) async {
  final dir = Platform.environment['BASEET_CAPTURE_DIR'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final image = await (boundary.currentContext!.findRenderObject()!
            as RenderRepaintBoundary)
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

  testWidgets('print preview at 1280px and 360px', (tester) async {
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

    final navigator = ConstantsManager.rootNavigatorKey.currentState!;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => PrintPreviewPage(document: demoDocument()),
      ),
    );
    await settle(tester);

    expect(find.text('معاينة الطباعة'), findsOneWidget);
    await capture(tester, boundary, 'print-preview-1280');

    // نفس الشاشة على موبايل ٣٦٠.
    tester.view.physicalSize = const Size(360, 800);
    await settle(tester);
    await capture(tester, boundary, 'print-preview-360');

    // طابعة حقيقية: سيرفر TCP محلي، وبندوس زرار «طباعة حرارية» بنفسه.
    tester.view.physicalSize = const Size(1280, 900);
    await settle(tester);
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
    print('preview sent ${received.length} bytes to the printer');
    expect(received, isNotEmpty, reason: 'الطابعة ما استلمتش أي بايت');
    await capture(tester, boundary, 'print-preview-sent-1280');
    await tester.runAsync(() => server.close());

    // نستنى شغل قاعدة البيانات اللي شغال في الخلفية يخلص: لو التست قفل
    // والاستعلام لسه مستني القفل، بيفضل مؤقت مفتوح والتست بيفشل.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump();
  });
}
