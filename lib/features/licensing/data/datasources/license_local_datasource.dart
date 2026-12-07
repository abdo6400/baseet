import 'dart:math';

import 'package:baseet/core/database/app_database.dart';
import 'package:sqflite/sqflite.dart';

/// تخزين حالة التفعيل في جدول الإعدادات، من غير أي سيرفر.
class LicenseLocalDataSource {
  static const deviceIdKey = 'license_device_id';
  static const codeKey = 'license_code';
  static const activatedAtKey = 'license_activated_at';
  static const trialStartKey = 'license_trial_started_at';

  /// المفاتيح دي مابتتنقلش مع النسخة الاحتياطية: التفعيل لكل جهاز لوحده.
  static const keys = [deviceIdKey, codeKey, activatedAtKey, trialStartKey];

  final AppDatabase database;
  LicenseLocalDataSource(this.database);

  Future<String?> read(String key) async {
    final db = await database.database;
    final rows = await db.query('store_settings',
        where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> write(String key, String value) async {
    final db = await database.database;
    await db.insert('store_settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// هوية الجهاز بتتولد مرة واحدة وتفضل ثابتة على الجهاز.
  Future<String> deviceId() async {
    final existing = await read(deviceIdKey);
    if (existing != null && existing.length >= 16) return existing;
    final random = Random.secure();
    final value = List<int>.generate(16, (_) => random.nextInt(256))
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    await write(deviceIdKey, value);
    return value;
  }

  /// عدد الفواتير اللي اتسجلت على الجهاز (كل الفواتير، حتى المرتجعة،
  /// لأن الفاتورة اتسجلت فعلًا).
  Future<int> invoiceCount() async {
    final db = await database.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM orders');
    return (rows.first['c'] as int?) ?? 0;
  }
}
