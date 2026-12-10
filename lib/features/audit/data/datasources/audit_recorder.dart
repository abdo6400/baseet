import 'package:sqflite/sqflite.dart';

import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/core/services/operation_context.dart';

import '../../domain/entities/audit_action.dart';

/// بيسجل العملية في سجل التدقيق جوه نفس معاملة العملية نفسها،
/// فمستحيل يحصل بيع من غير سطر في السجل، ومستحيل يتسجل سطر لبيع ما حصلش.
class AuditRecorder {
  final OperationContext clock;
  final ActorContext actors;

  AuditRecorder(this.clock, this.actors);

  Future<void> record(
    Transaction txn, {
    required AuditAction action,
    required String entity,
    String? entityId,
    required String description,
    double? amount,
    String? reference,
    Actor? actor,
  }) async {
    final who = actor ?? actors.actor;
    await txn.insert('audit_log', {
      'id': clock.newId('audit'),
      'at': clock.now().toIso8601String(),
      'staffId': who.isSystem ? null : who.id,
      'staffName': who.name,
      'action': action.name,
      'entity': entity,
      'entityId': entityId,
      'description': description,
      'amount': amount,
      'reference': reference,
    });
  }
}
