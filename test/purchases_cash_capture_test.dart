import 'dart:io';

import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/database/app_database.dart';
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

/// فاتورة كاش من الشاشات: المخزون بيزيد، واللي علينا للمورد مابيتحركش.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final tempDir = Directory.systemTemp.createTempSync('baseet_cash').path;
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
    // مورد واحد عشان الفاتورة تختاره لوحدها زي ما التطبيق بيعمل.
    final db = await sl<AppDatabase>().database;
    await db.insert('suppliers', {
      'id': 'sup_cash',
      'name': 'شركة الألبان',
      'phone': '0223456789',
      'notes': null,
      'totalDebt': 120.0,
      'createdAt': DateTime(2026, 12, 7).toIso8601String(),
    });
  });

  tearDownAll(() async => sl.reset());

  testWidgets('cash purchase adds stock and leaves the supplier debt alone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late dynamic db;
    late double debtBefore;
    final stockBefore = <String, int>{};
    await tester.runAsync(() async {
      db = await sl<AppDatabase>().database;
      debtBefore =
          ((await db.query('suppliers')).single['totalDebt'] as num).toDouble();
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
    await pumpUntilFound(tester, find.byType(Scaffold));
    await settle(tester);

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).push(AppRoutes.purchases);
    await pumpUntilFound(tester, find.text('فاتورة شراء'));
    await tapAndWait(
      tester,
      find.text('فاتورة شراء'),
      until: find.text('حفظ الفاتورة'),
    );
    await pumpUntilFound(tester, find.byType(ListTile));
    await settle(tester, rounds: 8);
    await pumpUntilFound(tester, find.textContaining('شركة الألبان'));
    await addLine(tester, find.byType(ListTile).first);
    await tapAndWait(tester, find.text('كاش'));
    await tapAndWait(
      tester,
      find.text('حفظ الفاتورة'),
      until: find.textContaining('PUR-'),
    );
    await pumpUntilGone(tester, find.text('حفظ الفاتورة'));
    await settle(tester, rounds: 8);
    await capture(tester, boundary, 'purchases-cash-1280');

    late List<Map<String, Object?>> purchases;
    late Map<String, Object?> supplier;
    late List<Map<String, Object?>> items;
    await tester.runAsync(() async {
      purchases = await db.query('purchases', orderBy: 'purchaseNumber ASC');
      supplier = (await db.query('suppliers')).single;
      items = await db.query(
        'purchase_items',
        where: 'purchaseId = ?',
        whereArgs: [purchases.last['id']],
      );
    });
    final cash = purchases.last;
    final productId = items.single['productId'] as String;
    final quantity = items.single['quantity'] as int;
    late int stockAfter;
    late String productName;
    await tester.runAsync(() async {
      final row = (await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      ))
          .single;
      stockAfter = row['stockQuantity'] as int;
      productName = row['name'] as String;
    });
    final debtAfter = (supplier['totalDebt'] as num).toDouble();

    // ignore: avoid_print
    print(
      'CASH DRIVE: ${cash['purchaseNumber']} '
      'total=${(cash['totalAmount'] as num).toStringAsFixed(2)} '
      'paid=${(cash['paidAmount'] as num).toStringAsFixed(2)} '
      'remaining=${(cash['remainingAmount'] as num).toStringAsFixed(2)} | '
      'debt ${debtBefore.toStringAsFixed(2)} -> '
      '${debtAfter.toStringAsFixed(2)} | '
      '$productName stock ${stockBefore[productId]} -> $stockAfter',
    );

    expect((cash['paymentMethod'] as String), 'cash');
    expect((cash['remainingAmount'] as num).toDouble(), 0);
    expect(
      (cash['paidAmount'] as num).toDouble(),
      (cash['totalAmount'] as num).toDouble(),
    );
    expect(debtAfter, debtBefore, reason: 'الكاش مابيزودش اللي علينا');
    expect(stockAfter, stockBefore[productId]! + quantity);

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
  });
}
