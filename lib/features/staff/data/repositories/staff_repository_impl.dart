import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';

import '../../domain/entities/staff_draft.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/repositories/staff_repository.dart';
import '../datasources/staff_local_datasource.dart';

class StaffRepositoryImpl implements StaffRepository {
  final StaffLocalDataSource local;
  StaffRepositoryImpl(this.local);

  @override
  Future<Either<Failure, List<StaffMember>>> list() =>
      repositoryCall(local.list);

  @override
  Future<Either<Failure, StaffMember>> save(StaffDraft draft) =>
      repositoryCall(() => local.save(draft));

  @override
  Future<Either<Failure, void>> delete(String id) =>
      repositoryCall(() => local.delete(id));

  @override
  Future<Either<Failure, bool>> verifyPin({
    required String staffId,
    required String pin,
  }) =>
      repositoryCall(() => local.verifyPin(staffId: staffId, pin: pin));

  @override
  Future<Either<Failure, StaffMember?>> session() =>
      repositoryCall(local.session);

  @override
  Future<Either<Failure, void>> setSession(String staffId) =>
      repositoryCall(() => local.setSession(staffId));
}
