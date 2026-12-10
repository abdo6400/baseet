import 'package:baseet/core/database/app_database.dart';

import '../models/audit_entry_model.dart';
import '../../domain/entities/audit_entry.dart';

class AuditLocalDataSource {
  final AppDatabase database;
  AuditLocalDataSource(this.database);

  Future<List<AuditEntry>> entries({
    DateTime? from,
    DateTime? to,
    String? staffId,
    int limit = 300,
  }) async {
    final db = await database.database;
    final where = <String>[];
    final args = <Object?>[];
    if (from != null) {
      where.add('at >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('at < ?');
      args.add(to.toIso8601String());
    }
    if (staffId != null && staffId.isNotEmpty) {
      where.add('staffId = ?');
      args.add(staffId);
    }
    final rows = await db.query(
      'audit_log',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'at DESC',
      limit: limit.clamp(1, 2000),
    );
    return rows.map(AuditEntryModel.fromMap).toList();
  }
}
