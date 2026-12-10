import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/get_pos_catalog_usecase.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:baseet/features/pos/presentation/blocs/checkout/checkout_bloc.dart';
import 'package:baseet/features/pos/presentation/pages/checkout_page.dart';
import 'package:baseet/features/shifts/data/datasources/shift_local_datasource.dart';
import 'package:baseet/features/shifts/presentation/cubits/shifts_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// صور الشاشات الجديدة: الدفع بالوردية، الورديات، الموظفين، سجل التدقيق،
/// وتقرير آخر اليوم — على التطبيق الحقيقي بقاعدة بيانات فيها حركة فعلية.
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
    for (final (family, paths) in [
      (
        'IBM Plex Sans Arabic',
        [
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
        ],
      ),
      (
        'Almarai',
        [
          'assets/fonts/almarai/Almarai-Regular.ttf',
          'assets/fonts/almarai/Almarai-Bold.ttf',
        ],
      ),
      (
        'Tajawal',
        [
          'assets/fonts/tajawal/Tajawal-Regular.ttf',
          'assets/fonts/tajawal/Tajawal-Bold.ttf',
        ],
      ),
    ]) {
      final loader = FontLoader(family);
      for (final path in paths) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  tearDownAll(() async => sl.reset());

  testWidgets('capture back office screens', (tester) async {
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

    final dir = Platform.environment['BASEET_CAPTURE_DIR'];
    Future<void> shoot(String name) async {
      if (dir == null) return;
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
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

    // حركة حقيقية: وردية مفتوحة، بيعتين، وبعدها بنصوّر.
    await tester.runAsync(() async {
      final shifts = sl<ShiftLocalDataSource>();
      final shift =
          await shifts.current() ??
          await shifts.open(
            staffId: 'staff_owner',
            staffName: 'المدير',
            openingCash: 200,
          );
      final products = (await sl<GetPosCatalogUseCase>()(
        const GetPosCatalogParams(),
      )).fold((_) => <dynamic>[], (list) => list);
      final checkout = sl<ProcessCheckoutUseCase>();
      await checkout(
        ProcessCheckoutParams(
          items: [CartItemEntity(product: products[0], quantity: 2)],
          paymentMethod: PaymentMethod.cash,
          shiftId: shift.id,
          staffId: 'staff_owner',
          staffName: 'المدير',
        ),
      );
      await checkout(
        ProcessCheckoutParams(
          items: [CartItemEntity(product: products[1], quantity: 1)],
          paymentMethod: PaymentMethod.card,
          shiftId: shift.id,
          staffId: 'staff_owner',
          staffName: 'المدير',
        ),
      );
      await sl<ShiftsCubit>().load();
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });

    Future<void> go(String path) async {
      await tester.runAsync(() async {
        sl<AppRouter>().router.go(path);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await settle(tester);
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await settle(tester);
      }
    }

    await go('/shifts');
    expect(tester.takeException(), isNull, reason: 'shifts');
    await shoot('backoffice-shifts-1280');

    await go('/more/staff');
    expect(tester.takeException(), isNull, reason: 'staff');
    await shoot('backoffice-staff-1280');

    await go('/more/audit');
    expect(tester.takeException(), isNull, reason: 'audit');
    await shoot('backoffice-audit-1280');

    await go('/reports/end-of-day');
    expect(tester.takeException(), isNull, reason: 'eod');
    await shoot('backoffice-end-of-day-1280');

    // شاشة الدفع: صنف في السلة، وبعدها الشاشة زي ما الكاشير بيفتحها.
    await tester.runAsync(() async {
      final products = (await sl<GetPosCatalogUseCase>()(
        const GetPosCatalogParams(),
      )).fold((_) => <dynamic>[], (list) => list);
      sl<CartBloc>().add(AddProductToCartEvent(products[0]));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await settle(tester);
    ConstantsManager.rootNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<CheckoutBloc>(
          create: (_) => sl<CheckoutBloc>(),
          child: const CheckoutPage(),
        ),
      ),
    );
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'checkout');
    await shoot('backoffice-checkout-1280');

    // ندوّر على فلوس سريعة ونشوف الباقي بيتحسب.
    final chip = find.text('500');
    if (chip.evaluate().isNotEmpty) {
      await tester.tap(chip.first, warnIfMissed: false);
      await settle(tester);
      await shoot('backoffice-checkout-change-1280');
    }

    // ومقاس الموبايل لنفس الشاشة.
    tester.view.physicalSize = const Size(390, 844);
    await settle(tester);
    await shoot('backoffice-checkout-390');
  });
}
