import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';

import '../entities/staff_draft.dart';
import '../entities/staff_member.dart';

abstract class StaffRepository {
  Future<Either<Failure, List<StaffMember>>> list();

  Future<Either<Failure, StaffMember>> save(StaffDraft draft);

  Future<Either<Failure, void>> delete(String id);

  /// بيتأكد إن الرقم السري بتاع الموظف صح (لو له رقم سري).
  Future<Either<Failure, bool>> verifyPin({
    required String staffId,
    required String pin,
  });

  /// الموظف اللي شغال على الجهاز دلوقتي.
  Future<Either<Failure, StaffMember?>> session();

  Future<Either<Failure, void>> setSession(String staffId);
}
