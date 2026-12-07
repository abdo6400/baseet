import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/features/purchases/presentation/cubits/purchases_cubit.dart';
import 'package:baseet/features/purchases/presentation/pages/purchases_page.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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
  await pumpUntil(tester, () => lineCount(tester) >= before,
      reason: 'إضافة سطر للفاتورة');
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

  testWidgets('supplier, credit purchase and cash purchase move stock and debt',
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

    ConstantsManager.rootNavigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<PurchasesCubit>(
          create: (_) => sl<PurchasesCubit>()..load(),
          child: const PurchasesPage(),
        ),
      ),
    );
    await pumpUntilFound(tester, find.text('مورد جديد'));
    await capture(tester, boundary, 'purchases-empty-1280');

    // 1) مورد جديد من الديالوج
    await tapAndWait(tester, find.text('مورد جديد'),
        until: find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, 'شركة الألبان');
    await tester.enterText(find.byType(TextField).last, '0223456789');
    await tapAndWait(tester, find.text('حفظ'),
        until: find.textContaining('شركة الألبان'));
    await capture(tester, boundary, 'purchases-supplier-1280');

    // 2) فاتورة شراء آجلة: صنفين (2 من الأول و1 من التاني)
    await tapAndWait(tester, find.text('فاتورة شراء'),
        until: find.text('حفظ الفاتورة'));
    await pumpUntilFound(tester, find.byType(ListTile));
    await settle(tester, rounds: 8);
    await tapAndWait(tester, find.byType(DropdownButtonFormField<String>),
        until: find.textContaining('شركة الألبان'));
    await tester.tap(find.textContaining('شركة الألبان').last);
    await tester.pump();
    await addLine(tester, find.byType(ListTile).first);
    await addLine(tester, find.byType(ListTile).first);
    await addLine(tester, find.byType(ListTile).at(1));
    await pumpUntil(tester, () => lineCount(tester) == 2,
        reason: 'سطرين في الفاتورة');
    await capture(tester, boundary, 'purchase-editor-lines-1280');

    await tapAndWait(tester, find.text('حفظ الفاتورة'),
        until: find.text('PUR-0001'));
    await capture(tester, boundary, 'purchases-after-1280');

    // 3) فاتورة كاش: صنف واحد
    await tapAndWait(tester, find.text('فاتورة شراء'),
        until: find.text('حفظ الفاتورة'));
    await capture(tester, boundary, 'cash-editor-1280');
    await pumpUntilFound(tester, find.byType(ListTile));
    await settle(tester, rounds: 8);
    await tapAndWait(tester, find.byType(DropdownButtonFormField<String>),
        until: find.textContaining('شركة الألبان'));
    await tester.tap(find.textContaining('شركة الألبان').last);
    await tester.pump();
    await addLine(tester, find.byType(ListTile).first);
    await tapAndWait(tester, find.text('كاش'));
    await tapAndWait(tester, find.text('حفظ الفاتورة'),
        until: find.text('PUR-0002'));

    // 4) شاشة الفاتورة على موبايل
    tester.view.physicalSize = const Size(360, 800);
    await settle(tester);
    await tapAndWait(tester, find.text('فاتورة شراء'),
        until: find.text('حفظ الفاتورة'));
    await pumpUntilFound(tester, find.byType(ListTile));
    await settle(tester, rounds: 8);
    await capture(tester, boundary, 'purchase-editor-360');

    late List<Map<String, Object?>> purchases;
    late Map<String, Object?> supplier;
    await tester.runAsync(() async {
      purchases = await db.query('purchases', orderBy: 'purchaseNumber ASC');
      supplier = (await db.query('suppliers')).single;
    });

    final credit = purchases[0];
    final cash = purchases[1];
    final creditItems = (await tester.runAsync(() => db.query('purchase_items',
            where: 'purchaseId = ?', whereArgs: [credit['id']]))) ??
        const [];
    final cashItems = (await tester.runAsync(() => db.query('purchase_items',
            where: 'purchaseId = ?', whereArgs: [cash['id']]))) ??
        const [];

    final creditTotal = (credit['totalAmount'] as num).toDouble();
    final cashTotal = (cash['totalAmount'] as num).toDouble();
    final debt = (supplier['totalDebt'] as num).toDouble();

    // المخزون والتكلفة لكل صنف اتشرى، من غير ما نفترض ترتيب القايمة.
    final bought = <String, int>{};
    for (final item in [...creditItems, ...cashItems]) {
      final id = item['productId'] as String;
      bought[id] = (bought[id] ?? 0) + (item['quantity'] as int);
    }
    final stockLines = <String>[];
    for (final entry in bought.entries) {
      final row = (await tester.runAsync(() =>
              db.query('products', where: 'id = ?', whereArgs: [entry.key])))!
          .single;
      final before = stockBefore[entry.key]!;
      final after = row['stockQuantity'] as int;
      stockLines.add('${row['name']}: $before->$after (+${entry.value})');
      expect(after, before + entry.value,
          reason: 'مخزون ${row['name']} مازادش بالكمية المشتراة');
      final lastCost = [
        ...creditItems.where((i) => i['productId'] == entry.key),
        ...cashItems.where((i) => i['productId'] == entry.key),
      ].last['unitCost'] as num;
      expect((row['buyPrice'] as num).toDouble(), lastCost.toDouble(),
          reason: 'تكلفة الصنف مابقتش سعر آخر شراء');
    }

    // ignore: avoid_print
    print('PURCHASE DRIVE: ${credit['purchaseNumber']} credit '
        'total=${creditTotal.toStringAsFixed(2)} '
        'remaining=${(credit['remainingAmount'] as num).toStringAsFixed(2)} '
        'lines=${creditItems.length} | '
        '${cash['purchaseNumber']} cash total=${cashTotal.toStringAsFixed(2)} '
        'remaining=${(cash['remainingAmount'] as num).toStringAsFixed(2)} '
        'lines=${cashItems.length} | debt=${debt.toStringAsFixed(2)} | '
        'stock ${stockLines.join(', ')}');

    expect(purchases, hasLength(2));
    expect(creditItems.length, 2,
        reason: 'الفاتورة الآجلة لازم يكون فيها صنفين');
    expect(creditItems.map((i) => i['quantity']).toList()..sort(), [1, 2]);
    expect(cashItems, hasLength(1));
    expect(cashItems.single['quantity'], 1);
    final creditSum = creditItems.fold<double>(
        0.0,
        (double sum, Map<String, Object?> i) =>
            sum + (i['unitCost'] as num).toDouble() * (i['quantity'] as int));
    expect(creditTotal, double.parse(creditSum.toStringAsFixed(2)));

    expect((credit['remainingAmount'] as num).toDouble(), creditTotal);
    expect((cash['remainingAmount'] as num).toDouble(), 0);
    expect(debt, creditTotal, reason: 'الكاش مالوش دعوة باللي علينا');
  });
}
