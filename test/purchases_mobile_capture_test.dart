import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/purchases/presentation/cubits/purchase_editor_cubit.dart';
import 'package:baseet/features/purchases/presentation/pages/purchase_editor_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/drive_harness.dart';

/// شاشة فاتورة الشراء على موبايل 360: هل ينفع تضيف صنف من غير كيبورد؟
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final tempDir = Directory.systemTemp.createTempSync('baseet_mobile').path;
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

  testWidgets('purchase editor on a 360px phone', (tester) async {
    // مؤشر الكتابة بينور ويطفي بطايمر، وده بيخلي الاختبار يلاقي تايمر معلّق.
    EditableText.debugDeterministicCursor = true;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() async {
      final db = await sl<AppDatabase>().database;
      await db.insert('suppliers', {
        'id': 'sup_mobile',
        'name': 'شركة الألبان',
        'phone': '0223456789',
        'notes': null,
        'totalDebt': 0.0,
        'createdAt': DateTime(2026, 12, 7).toIso8601String(),
      });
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

    ConstantsManager.rootNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<PurchaseEditorCubit>(
          create: (_) => sl<PurchaseEditorCubit>()..load(),
          child: const PurchaseEditorPage(),
        ),
      ),
    );
    await pumpUntilFound(tester, find.text('حفظ الفاتورة'));
    await pumpUntilFound(tester, find.byType(ListTile));
    await settle(tester, rounds: 10);
    await capture(tester, boundary, 'purchase-editor-360');

    // نطفي أي مؤشر كتابة ونسيب تايمراته تخلص قبل ما الاختبار يقفل.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 2));
    // بنسيب الوقت الحقيقي يخلص أي شغل لسه شغال قبل قفل الاختبار.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();

    // نستنى شغل قاعدة البيانات اللي شغال في الخلفية يخلص: لو التست قفل
    // والاستعلام لسه مستني القفل، بيفضل مؤقت مفتوح والتست بيفشل.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump();
  });
}
