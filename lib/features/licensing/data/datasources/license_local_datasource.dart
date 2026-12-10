import 'dart:math';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/licensing/domain/services/license_store.dart';
import 'package:sqflite/sqflite.dart';

/// تخزين حالة التفعيل في جدول الإعدادات، من غير أي سيرفر.
class LicenseLocalDataSource implements LicenseStore {
  static const deviceIdKey = LicenseStore.deviceIdKey;
  static const codeKey = LicenseStore.codeKey;
  static const activatedAtKey = LicenseStore.activatedAtKey;
  static const trialStartKey = LicenseStore.trialStartKey;
  static const keys = LicenseStore.keys;

  final AppDatabase database;
  LicenseLocalDataSource(this.database);

  @override
  Future<String?> read(String key) async {
    final db = await database.database;
    final rows = await db.query(
      'store_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  @override
  Future<void> write(String key, String value) async {
    final db = await database.database;
    await db.insert(
        'store_settings',
        {
          'key': key,
          'value': value,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// هوية الجهاز بتتولد مرة واحدة وتفضل ثابتة على الجهاز.
  @override
  Future<String> deviceId() async {
    final existing = await read(deviceIdKey);
    if (existing != null && existing.length >= 16) return existing;
    final random = Random.secure();
    final value = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    await write(deviceIdKey, value);
    return value;
  }

  /// عدد الفواتير اللي اتسجلت على الجهاز (كل الفواتير، حتى المرتجعة،
  /// لأن الفاتورة اتسجلت فعلًا).
  @override
  Future<int> invoiceCount() async {
    final db = await database.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM orders');
    return (rows.first['c'] as int?) ?? 0;
  }
}
