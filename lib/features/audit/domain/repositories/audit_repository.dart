import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';

import '../entities/audit_entry.dart';

abstract class AuditRepository {
  Future<Either<Failure, List<AuditEntry>>> entries({
    DateTime? from,
    DateTime? to,
    String? staffId,
    int limit = 300,
  });
}
