import 'dart:io';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/core/services/system_notifications.dart';
import 'package:baseet/features/notifications/data/datasources/notifications_local_datasource.dart';
import 'package:baseet/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:baseet/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:baseet/features/notifications/presentation/cubits/notifications_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// سياق ثابت الوقت وبيرقم المعرّفات، عشان كل إشعار ياخد id مختلف.
class FixedContext implements OperationContext {
  FixedContext(this._now);
  final DateTime _now;
  int _counter = 0;

  @override
  DateTime now() => _now;

  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// بيسجّل كل تنبيه طلع على نظام التشغيل، عشان نتأكد إنه هو هو اللي في الجرس.
class RecordingSystemNotifications implements SystemNotifications {
  final List<SystemAlert> alerts = [];
  int initializeCalls = 0;

  @override
  Future<void> initialize() async => initializeCalls++;

  @override
  Future<void> show(SystemAlert alert) async => alerts.add(alert);
}

/// إشعارات النظام والجرس لازم يقولوا نفس الكلام، وكل تنبيه يطلع مرة واحدة بس.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Database db;
  late AppDatabase database;
  late RecordingSystemNotifications system;

  setUp(() async {
    final dir = Directory.systemTemp.createTempSync('baseet_notif');
    db = await databaseFactoryFfi.openDatabase('${dir.path}/test.db');
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    system = RecordingSystemNotifications();

    await db.insert('categories', {
      'id': 'c1',
      'name': 'بقالة',
      'iconName': 'grid',
    });
    // واحد قرب يخلص، وواحد خلص خالص.
    await db.insert('products', {
      'id': 'p1',
      'name': 'لبن',
      'barcode': '1',
      'categoryId': 'c1',
      'categoryName': 'بقالة',
      'buyPrice': 30.0,
      'sellPrice': 50.0,
      'stockQuantity': 1,
      'minStockLimit': 2,
    });
    await db.insert('products', {
      'id': 'p2',
      'name': 'رز',
      'barcode': '2',
      'categoryId': 'c1',
      'categoryName': 'بقالة',
      'buyPrice': 20.0,
      'sellPrice': 35.0,
      'stockQuantity': 0,
      'minStockLimit': 2,
    });
    await db.insert('customers', {
      'id': 'cst1',
      'name': 'أحمد',
      'phone': '0100',
      'totalDebt': 135.0,
      'creditLimit': 3000.0,
      'status': 'regular',
    });
    await db.insert('orders', {
      'id': 'o1',
      'invoiceNumber': 'INV-9001',
      'totalAmount': 135.0,
      'paidAmount': 135.0,
      'remainingAmount': 0.0,
      'paymentMethod': 'cash',
      'customerId': null,
      'createdAt': DateTime(2026, 12, 7, 10).toIso8601String(),
      'status': 'completed',
    });
  });

  tearDown(() async => db.close());

  NotificationsCubit buildCubit() {
    final source = NotificationsLocalDataSource(
      database,
      FixedContext(DateTime(2026, 12, 7, 12)),
    );
    final repository = NotificationsRepositoryImpl(source);
    return NotificationsCubit(
      LoadNotificationsUseCase(repository),
      MarkNotificationReadUseCase(repository),
      MarkAllNotificationsReadUseCase(repository),
      system,
    );
  }

  test(
    'كل تنبيه جديد بيطلع على نظام التشغيل مرة واحدة، وبنفس كلام الجرس',
    () async {
      final cubit = buildCubit();
      await cubit.load();

      // أربع تنبيهات: لبن، رز، مديونية عميل، ملخص اليوم.
      expect(cubit.state.items.length, 4);
      expect(system.alerts.length, 4);

      // كل تنبيه في الجرس له تنبيه نظام بنفس الرقم ونفس العنوان ونفس النص.
      final bell = {for (final item in cubit.state.items) item.id: item};
      for (final alert in system.alerts) {
        final item = bell[alert.id];
        expect(item, isNotNull, reason: 'تنبيه نظام مش موجود في الجرس');
        expect(alert.title, item!.title);
        expect(alert.body, item.body);
        expect(alert.severity, item.severity);
      }

      // المخزون اللي خلص بيطلع «خطر»، واللي قرب يخلص «تنبيه».
      final byTitle = {
        for (final alert in system.alerts)
          '${alert.title}|${alert.body}': alert,
      };
      expect(byTitle['المنتج قرب يخلص|رز — فاضل 0 فقط']!.severity, 'danger');
      expect(byTitle['المنتج قرب يخلص|لبن — فاضل 1 فقط']!.severity, 'warning');

      // تحديث تاني في نفس اليوم: مفيش جديد، فمفيش إشعار نظام متكرر.
      await cubit.load();
      expect(cubit.state.items.length, 4);
      expect(system.alerts.length, 4, reason: 'التنبيهات اتكررت على النظام');

      await cubit.close();
    },
  );
}
