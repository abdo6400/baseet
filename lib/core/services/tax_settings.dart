import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:sqflite/sqflite.dart';

/// إعدادات الضريبة: هل متفعلة وكام في المية.
class TaxSettings {
  final bool enabled;
  final double ratePercent;

  const TaxSettings({this.enabled = false, this.ratePercent = 0});

  bool get active => enabled && ratePercent > 0;

  /// الضريبة على مبلغ قبل الضريبة، بالقرش.
  double taxFor(double subtotal) =>
      active ? Money.round(subtotal * ratePercent / 100) : 0;
}

/// بتقرا وتحفظ إعدادات الضريبة من store_settings.
class TaxSettingsStore {
  static const String enabledKey = 'taxEnabled';
  static const String rateKey = 'taxRate';

  final AppDatabase database;
  TaxSettingsStore(this.database);

  Future<TaxSettings> read() async {
    final db = await database.database;
    final rows = await db.query(
      'store_settings',
      where: 'key IN (?, ?)',
      whereArgs: [enabledKey, rateKey],
    );
    String? value(String key) => rows
        .where((row) => row['key'] == key)
        .map((row) => row['value'] as String)
        .firstOrNull;
    return TaxSettings(
      enabled: value(enabledKey) == '1',
      ratePercent: double.tryParse(value(rateKey) ?? '') ?? 0,
    );
  }

  Future<void> save(TaxSettings settings) async {
    final db = await database.database;
    await db.transaction((txn) async {
      await txn.insert(
          'store_settings',
          {
            'key': enabledKey,
            'value': settings.enabled ? '1' : '0',
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert(
          'store_settings',
          {
            'key': rateKey,
            'value': settings.ratePercent.toString(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }
}
