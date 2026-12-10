import '../../domain/entities/audit_action.dart';
import '../../domain/entities/audit_entry.dart';

class AuditEntryModel extends AuditEntry {
  const AuditEntryModel({
    required super.id,
    required super.at,
    super.staffId,
    required super.staffName,
    required super.action,
    required super.entity,
    super.entityId,
    required super.description,
    super.amount,
    super.reference,
  });

  factory AuditEntryModel.fromMap(Map<String, Object?> map) {
    return AuditEntryModel(
      id: map['id'] as String,
      at: DateTime.parse(map['at'] as String),
      staffId: map['staffId'] as String?,
      staffName: map['staffName'] as String? ?? '',
      action:
          AuditAction.fromName(map['action'] as String?) ??
          AuditAction.settingsUpdated,
      entity: map['entity'] as String? ?? '',
      entityId: map['entityId'] as String?,
      description: map['description'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble(),
      reference: map['reference'] as String?,
    );
  }
}
