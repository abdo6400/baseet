import 'package:equatable/equatable.dart';

import 'audit_action.dart';

/// سطر واحد في سجل التدقيق: مين عمل إيه وامتى، وعلى أنهي مستند، وبكام.
class AuditEntry extends Equatable {
  final String id;
  final DateTime at;
  final String? staffId;
  final String staffName;
  final AuditAction action;
  final String entity;
  final String? entityId;

  /// وصف بالعربي يتقري لوحده من غير ما تفتح المستند.
  final String description;
  final double? amount;
  final String? reference;

  const AuditEntry({
    required this.id,
    required this.at,
    this.staffId,
    required this.staffName,
    required this.action,
    required this.entity,
    this.entityId,
    required this.description,
    this.amount,
    this.reference,
  });

  @override
  List<Object?> get props => [
        id,
        at,
        staffId,
        staffName,
        action,
        entity,
        entityId,
        description,
        amount,
        reference,
      ];
}
