import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/staff_draft.dart';
import '../entities/staff_member.dart';
import '../repositories/staff_repository.dart';
import '../services/pin_hasher.dart';

class GetStaffUseCase extends NoParamsUseCase<List<StaffMember>> {
  final StaffRepository repository;
  GetStaffUseCase(this.repository);

  @override
  Future<Either<Failure, List<StaffMember>>> call() => repository.list();
}

class SaveStaffUseCase extends ParamsUseCase<StaffMember, StaffDraft> {
  final StaffRepository repository;
  SaveStaffUseCase(this.repository);

  @override
  Future<Either<Failure, StaffMember>> call(StaffDraft params) async {
    final name = params.name.trim();
    if (name.isEmpty) {
      return const Left(ValidationFailure(message: 'staff.error_name'));
    }
    if (name.length > 40) {
      return const Left(ValidationFailure(message: 'staff.error_name'));
    }
    final pin = params.pin;
    if (pin != null && pin.isNotEmpty && !PinHasher.isValidPin(pin)) {
      return const Left(ValidationFailure(message: 'staff.error_pin'));
    }
    return repository.save(
      StaffDraft(
        id: params.id,
        name: name,
        role: params.role,
        permissions: params.permissions,
        pin: pin,
        phone: params.phone?.trim(),
        isActive: params.isActive,
      ),
    );
  }
}

class DeleteStaffUseCase extends ParamsUseCase<void, String> {
  final StaffRepository repository;
  DeleteStaffUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) =>
      repository.delete(params);
}

class VerifyStaffPinUseCase extends ParamsUseCase<bool, VerifyStaffPinParams> {
  final StaffRepository repository;
  VerifyStaffPinUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(VerifyStaffPinParams params) =>
      repository.verifyPin(staffId: params.staffId, pin: params.pin);
}

class VerifyStaffPinParams {
  final String staffId;
  final String pin;
  const VerifyStaffPinParams({required this.staffId, required this.pin});
}

class GetStaffSessionUseCase extends NoParamsUseCase<StaffMember?> {
  final StaffRepository repository;
  GetStaffSessionUseCase(this.repository);

  @override
  Future<Either<Failure, StaffMember?>> call() => repository.session();
}

class SetStaffSessionUseCase extends ParamsUseCase<void, String> {
  final StaffRepository repository;
  SetStaffSessionUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) =>
      repository.setSession(params);
}
