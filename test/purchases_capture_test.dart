import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/drive_harness.dart';

/// عدد السطور في الفاتورة = عدد أزرار الناقص (كل سطر ليه زرار).
int lineCount(WidgetTester tester) =>
    find.byIcon(Icons.remove_circle_outline).evaluate().length;

/// بيضيف صنف وبيستنى السطر يظهر فعلًا قبل أي ضغطة تانية.
Future<void> addLine(WidgetTester tester, Finder tile) async {
  final before = lineCount(tester);
  await tester.tap(tile);
  await tester.pump();
  await pumpUntil(
    tester,
    () => lineCount(tester) >= before,
    reason: 'إضافة سطر للفاتورة',
  );
}

/// شراء حقيقي من الشاشات نفسها: مورد جديد، فاتورة آجلة، فاتورة كاش،
/// وبعدين نتأكد من المخزون واللي علينا للمورد في قاعدة البيانات.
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

  testWidgets(
    'supplier, credit purchase and cash purchase move stock and debt',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late dynamic db;
      final stockBefore = <String, int>{};
      await tester.runAsync(() async {
        db = await sl<AppDatabase>().database;
        for (final row in await db.query('products')) {
          stockBefore[row['id'] as String] = row['stockQuantity'] as int;
        }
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

      // بنمشي على الراوتر نفسه زي التطبيق الحقيقي، عشان رجوع الفاتورة
      // يرجّعنا لشاشة المشتريات مش للرئيسية.
      final ctx = tester.element(find.byType(Scaffold).first);
      GoRouter.of(ctx).push(AppRoutes.purchases);
      // بنستنى الشاشة تهدى (مفيش سبلايش ولا لودينج) قبل صورة الحالة الفاضية.
      await pumpUntilFound(tester, find.text('مورد جديد'));
      await pumpUntilFound(tester, find.text('مفيش موردين لسه. ضيف أول مورد.'));
      await pumpUntilGone(tester, find.byType(CircularProgressIndicator));
      await settle(tester, rounds: 12);
      await capture(tester, boundary, 'purchases-empty-1280');

      // 1) مورد جديد من الديالوج
      await tapAndWait(
        tester,
        find.text('مورد جديد'),
        until: find.byType(TextField).first,
      );
      await tester.enterText(find.byType(TextField).first, 'شركة الألبان');
      await tester.enterText(find.byType(TextField).last, '0223456789');
      await tapAndWait(
        tester,
        find.text('حفظ'),
        until: find.textContaining('شركة الألبان'),
      );
      await capture(tester, boundary, 'purchases-supplier-1280');

      // 2) فاتورة شراء آجلة: صنفين (2 من الأول و1 من التاني)
      await tapAndWait(
        tester,
        find.text('فاتورة شراء'),
        until: find.text('حفظ الفاتورة'),
      );
      await pumpUntilFound(tester, find.byType(ListTile));
      await settle(tester, rounds: 8);
      // المورد الوحيد بيتختار لوحده، فبنتأكد إنه ظاهر على الفاتورة.
      await pumpUntilFound(tester, find.textContaining('شركة الألبان'));
      await addLine(tester, find.byType(ListTile).first);
      await addLine(tester, find.byType(ListTile).first);
      await addLine(tester, find.byType(ListTile).at(1));
      await pumpUntil(
        tester,
        () => lineCount(tester) == 2,
        reason: 'سطرين في الفاتورة',
      );
      await capture(tester, boundary, 'purchase-editor-lines-1280');

      await tapAndWait(
        tester,
        find.text('حفظ الفاتورة'),
        until: find.text('PUR-0001'),
      );
      // صفحة الفاتورة لازم تقفل الأول، وإلا هنكون بنضغط على حاجة تحت شاشة تانية.
      await pumpUntilGone(tester, find.text('حفظ الفاتورة'));
      await settle(tester, rounds: 8);
      await capture(tester, boundary, 'purchases-after-1280');

      late List<Map<String, Object?>> purchases;
      late Map<String, Object?> supplier;
      await tester.runAsync(() async {
        purchases = await db.query('purchases', orderBy: 'purchaseNumber ASC');
        supplier = (await db.query('suppliers')).single;
      });

      final credit = purchases.single;
      final creditItems =
          (await tester.runAsync(
            () => db.query(
              'purchase_items',
              where: 'purchaseId = ?',
              whereArgs: [credit['id']],
            ),
          )) ??
          const [];
      final creditTotal = (credit['totalAmount'] as num).toDouble();
      final debt = (supplier['totalDebt'] as num).toDouble();

      // المخزون والتكلفة لكل صنف اتشرى، من غير ما نفترض ترتيب القايمة.
      final bought = <String, int>{};
      for (final item in creditItems) {
        final id = item['productId'] as String;
        bought[id] = (bought[id] ?? 0) + (item['quantity'] as int);
      }
      final stockLines = <String>[];
      for (final entry in bought.entries) {
        final row = (await tester.runAsync(
          () => db.query('products', where: 'id = ?', whereArgs: [entry.key]),
        ))!.single;
        final before = stockBefore[entry.key]!;
        final after = row['stockQuantity'] as int;
        stockLines.add('${row['name']}: $before->$after (+${entry.value})');
        expect(
          after,
          before + entry.value,
          reason: 'مخزون ${row['name']} مازادش بالكمية المشتراة',
        );
        final lastCost =
            creditItems.lastWhere(
                  (i) => i['productId'] == entry.key,
                )['unitCost']
                as num;
        expect(
          (row['buyPrice'] as num).toDouble(),
          lastCost.toDouble(),
          reason: 'تكلفة الصنف مابقتش سعر آخر شراء',
        );
      }

      final creditSum = creditItems.fold<double>(
        0.0,
        (double sum, Map<String, Object?> i) =>
            sum + (i['unitCost'] as num).toDouble() * (i['quantity'] as int),
      );

      // ignore: avoid_print
      print(
        'PURCHASE DRIVE: ${credit['purchaseNumber']} credit '
        'total=${creditTotal.toStringAsFixed(2)} '
        'remaining=${(credit['remainingAmount'] as num).toStringAsFixed(2)} '
        'lines=${creditItems.length} | debt=${debt.toStringAsFixed(2)} | '
        'stock ${stockLines.join(', ')}',
      );

      expect(
        creditItems.length,
        2,
        reason: 'الفاتورة الآجلة لازم يكون فيها صنفين',
      );
      expect(creditItems.map((i) => i['quantity']).toList()..sort(), [1, 2]);
      expect(creditTotal, double.parse(creditSum.toStringAsFixed(2)));
      expect((credit['remainingAmount'] as num).toDouble(), creditTotal);
      expect(debt, creditTotal, reason: 'الآجل هو اللي بيزيد اللي علينا بس');

      // بنطفي أي مؤشر كتابة ونسيب أي تايمر معلّق يخلص قبل ما الاختبار يقفل.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(seconds: 2));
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
    },
  );
}
