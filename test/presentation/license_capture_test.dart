import 'dart:io';
import 'dart:ui' as ui;

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/licensing/data/datasources/license_local_datasource.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// لقطات التفعيل: سطر التجربة، شاشة التفعيل (فاضية وبخطأ)، والبانر
/// بعد ما التجربة تخلص. الأرقام كلها من قاعدة البيانات نفسها.
/// آخر نص اتنسخ من شاشة التفعيل.
String? copiedText;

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
    // النسخ بيتكتب في الحافظة: بنمسك النص عشان نتأكد إنه كود الجهاز
    // نفسه، والمنصة مش موجودة في التست فبنرد على القناة بنفسنا.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  tearDownAll(() async => sl.reset());

  testWidgets('license screens at 1280px', (tester) async {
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

    final capture = Platform.environment['BASEET_CAPTURE_DIR'];
    Future<void> shoot(String name) async {
      if (capture == null) return;
      await tester.runAsync(() async {
        final image = await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        await Directory(capture).create(recursive: true);
        await File('$capture/$name-1280.png').writeAsBytes(bytes);
        image.dispose();
      });
    }

    Future<void> go(String path) async {
      await tester.runAsync(() async {
        sl<AppRouter>().router.go(path);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      });
      await settle(tester);
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await settle(tester);
      }
    }

    // حالة التفعيل بتتقرا من قاعدة البيانات، فبنقراها في زمن حقيقي.
    await tester.runAsync(() => sl<LicenseCubit>().refresh());
    await settle(tester);

    // ١) الرئيسية في التجربة: سطر واحد باللي هيخلص الأول.
    await go('/home');
    expect(find.textContaining('نسخة تجريبية'), findsOneWidget);
    await shoot('home-trial');

    // ٢) شاشة التفعيل فاضية.
    await go('/activation');
    // كود الجهاز بيتقرا من قاعدة البيانات، فبنستنى زمن حقيقي أكتر من مرة.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await settle(tester);
    }
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            RegExp(r'^[0-9A-Z]{8}$').hasMatch(widget.data ?? ''),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('كود الجهاز'), findsWidgets);
    // الخانة فاضية لازم توري «الصق الكود هنا» مش عنوان بس.
    expect(find.text('الصق الكود هنا'), findsOneWidget);
    await shoot('activation');

    // ٢ب) بعد النسخ: سطر صغير بيقول اتعمل إيه، بدل رسالة طايرة.
    await tester.tap(find.text('نسخ الكود'));
    await tester.pump();
    await settle(tester);
    expect(find.text('اتنسخ. ابعته في رسالة.'), findsOneWidget);
    expect(copiedText, isNotNull, reason: 'الزر لازم ينسخ كود الجهاز');
    expect(copiedText, matches(RegExp(r'^[0-9A-Z]{8}$')));
    await shoot('activation-copied');

    // ٣) شاشة التفعيل بكود غلط: رسالة الخطأ بتقول يعمل إيه.
    await tester.enterText(find.byType(TextField), 'ZZZZ-0000-1111');
    await tester.pump();
    await tester.tap(find.text('فعّل البرنامج'));
    await tester.pump();
    // التحقق محتاج قراءة من قاعدة البيانات، فبنستنى زمن حقيقي.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await settle(tester);
    expect(find.textContaining('الكود مش كامل'), findsOneWidget);
    await shoot('activation-error');

    // ٣ب) كود سليم الطول والنسخة بمفتاح مش متظبط: رسالة صريحة
    // إن التفعيل مش متظبط، مش رسالة بتلوم المحل.
    await tester.enterText(find.byType(TextField), 'A' * 116);
    await tester.pump();
    await tester.tap(find.text('فعّل البرنامج'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await settle(tester);
    expect(find.textContaining('التفعيل مش متظبط'), findsOneWidget);
    await shoot('activation-not-configured');

    // ٤) بعد ما التجربة تخلص: بانر واضح والبيانات زي ما هي.
    await tester.runAsync(() async {
      final db = await sl<AppDatabase>().database;
      await db.insert(
          'store_settings',
          {
            'key': LicenseLocalDataSource.trialStartKey,
            'value': DateTime.now()
                .subtract(const Duration(days: 40))
                .toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      await sl<LicenseCubit>().refresh();
    });
    await go('/home');
    await tester.runAsync(() => sl<LicenseCubit>().refresh());
    await settle(tester);
    expect(find.textContaining('التجربة خلصت'), findsWidgets);
    await shoot('home-ended');

    // ٥) الإعدادات: صف التفعيل بالعدّادين.
    await go('/more');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await settle(tester);
    // الصف تحت في الصفحة، فبننزل ليه قبل اللقطة.
    await tester.scrollUntilVisible(
      find.text('تفعيل البرنامج'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    await shoot('settings-license');
    expect(find.textContaining('تفعيل البرنامج'), findsWidgets);

    expect(tester.takeException(), isNull);
  });
}
