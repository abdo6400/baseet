import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/audit_entry.dart';
import '../repositories/audit_repository.dart';

class AuditQuery extends Equatable {
  final DateTime? from;
  final DateTime? to;
  final String? staffId;
  final int limit;

  const AuditQuery({this.from, this.to, this.staffId, this.limit = 300});

  @override
  List<Object?> get props => [from, to, staffId, limit];
}

class GetAuditEntriesUseCase
    extends ParamsUseCase<List<AuditEntry>, AuditQuery> {
  final AuditRepository repository;
  GetAuditEntriesUseCase(this.repository);

  @override
  Future<Either<Failure, List<AuditEntry>>> call(AuditQuery params) =>
      repository.entries(
        from: params.from,
        to: params.to,
        staffId: params.staffId,
        limit: params.limit,
      );
}
