import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/pos/domain/usecases/get_pos_catalog_usecase.dart';
import 'package:baseet/features/shifts/presentation/cubits/shifts_cubit.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/checkout/checkout_bloc.dart';
import 'package:baseet/features/pos/presentation/pages/checkout_page.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/test_sale.dart';

/// بيع حقيقي من أوله لآخره: صنف في السلة، تأكيد البيع، وبعد علامة النجاح
/// بتفتح معاينة الفاتورة اللي اتسجلت، وبندوس طباعة على طابعة حقيقية.
Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> realTime(WidgetTester tester, int ms) =>
    tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));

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

  testWidgets('a completed sale opens its receipt and prints it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // طابعة حقيقية: سيرفر TCP محلي.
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

    // صنف حقيقي من قاعدة البيانات في السلة (زي ما الكاشير بيضيفه)
    await tester.runAsync(() async {
      final result = await sl<GetPosCatalogUseCase>()(
        const GetPosCatalogParams(),
      );
      final products = result.fold((_) => <ProductEntity>[], (list) => list);
      // ignore: avoid_print
      print('CATALOG: ${products.length} products');
      sl<CartBloc>().add(AddProductToCartEvent(products.first));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester, rounds: 10);

    // وردية مفتوحة: البيع بقى لازم يكون جوه وردية.
    await tester.runAsync(() async {
      await openTestShift(await sl<AppDatabase>().database);
      await sl<ShiftsCubit>().load();
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });

    // شاشة تأكيد البيع زي ما بتفتح من نقطة البيع (نفس الصفحة والـ bloc)
    final navigator = ConstantsManager.rootNavigatorKey.currentState!;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<CheckoutBloc>(
          create: (_) => sl<CheckoutBloc>(),
          child: const CheckoutPage(),
        ),
      ),
    );
    await settle(tester);
    await capture(tester, boundary, 'post-sale-checkout-1280');

    // دفع وطباعة: الفاتورة تتسجل، وبعدين معاينة الطباعة تفتح.
    await tester.ensureVisible(find.text('دفع وطباعة'));
    await settle(tester, rounds: 6);
    await tester.tap(find.text('دفع وطباعة'));
    await realTime(tester, 1200);
    await settle(tester, rounds: 25);
    await realTime(tester, 1200);
    await settle(tester, rounds: 25);

    expect(
      find.text('معاينة الطباعة'),
      findsOneWidget,
      reason: 'معاينة الفاتورة ما فتحتش بعد البيع',
    );
    await capture(tester, boundary, 'post-sale-preview-1280');

    // طباعة حرارية حقيقية من المعاينة
    final printButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'طباعة حرارية'),
    );
    await tester.runAsync(() async {
      printButton.onPressed!();
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await settle(tester);

    // ignore: avoid_print
    print('post-sale print sent ${received.length} bytes');
    expect(received, isNotEmpty, reason: 'الطابعة ما استلمتش أي بايت');
    await capture(tester, boundary, 'post-sale-sent-1280');
    await tester.runAsync(() => server.close());
  });
}
