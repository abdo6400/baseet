import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';
import '../datasources/audit_local_datasource.dart';
import '../../domain/entities/audit_entry.dart';
import '../../domain/repositories/audit_repository.dart';

class AuditRepositoryImpl implements AuditRepository {
  final AuditLocalDataSource local;
  AuditRepositoryImpl(this.local);

  @override
  Future<Either<Failure, List<AuditEntry>>> entries({
    DateTime? from,
    DateTime? to,
    String? staffId,
    int limit = 300,
  }) =>
      repositoryCall(() => local.entries(
            from: from,
            to: to,
            staffId: staffId,
            limit: limit,
          ));
}
