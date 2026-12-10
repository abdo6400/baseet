import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';

class SettingsLocalDataSource {
  final AppDatabase database;

  /// اختياري عشان الاختبارات والاستخدام القديم يفضل شغال.
  final AuditRecorder? audit;

  SettingsLocalDataSource(this.database, [this.audit]);

  /// مسح كل بيانات المحل، ومعاه سطر في سجل التدقيق جوه نفس المعاملة.
  Future<void> clearData() => database.clearAllData(
        withinTransaction: (txn) async {
          await audit?.record(
            txn,
            action: AuditAction.dataCleared,
            entity: 'settings',
            description: 'مسح كل بيانات المحل',
          );
        },
      );

  /// رجوع بيانات العرض التجريبي، وبيتسجل برضه في السجل.
  Future<void> restoreDemoData() => database.reseedDemoData(
        withinTransaction: (txn) async {
          await audit?.record(
            txn,
            action: AuditAction.dataRestored,
            entity: 'settings',
            description: 'استرجاع بيانات العرض التجريبي',
          );
        },
      );
}
