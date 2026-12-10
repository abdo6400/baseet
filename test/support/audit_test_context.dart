import 'package:baseet/core/services/operation_context.dart';

/// سياق ثابت للوقت، وأي دي فريد، عشان أكتر من سطر في السجل مايتصادموش.
class AuditTestContext implements OperationContext {
  int _counter = 0;

  @override
  DateTime now() => DateTime(2026, 10, 17, 12);

  @override
  String newId(String prefix) => '${prefix}_${_counter++}';
}
