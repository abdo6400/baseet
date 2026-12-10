import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/more_settings/data/datasources/settings_local_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/audit_test_context.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late SettingsLocalDataSource settings;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    settings = SettingsLocalDataSource(
      database,
      AuditRecorder(AuditTestContext(), MutableActorContext()),
    );
  });
  tearDown(() async {
    await db.close();
  });

  test('مسح بيانات المحل بيتسجل في سجل التدقيق', () async {
    await db.insert('store_settings', {'key': 'name', 'value': 'My shop'});
    await settings.clearData();
    final rows = await db.query('audit_log');
    expect(rows, hasLength(1));
    expect(rows.single['action'], 'dataCleared');
    expect(rows.single['entity'], 'settings');
    expect((await db.query('orders')), isEmpty);
  });

  test('رجوع البيانات التجريبية بيتسجل في سجل التدقيق', () async {
    await settings.restoreDemoData();
    final rows = await db.query('audit_log');
    expect(rows, hasLength(1));
    expect(rows.single['action'], 'dataRestored');
  });
}
