import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/staff_member.dart';
import '../../domain/entities/staff_permission.dart';
import '../../domain/usecases/staff_usecases.dart';

class StaffSessionState extends Equatable {
  final StaffMember? staff;
  final bool loading;
  final String? error;

  const StaffSessionState({this.staff, this.loading = false, this.error});

  StaffSessionState copyWith({
    StaffMember? staff,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return StaffSessionState(
      staff: staff ?? this.staff,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [staff, loading, error];
}

/// الموظف اللي شغال على الجهاز دلوقتي. البرنامج بيفتح عليه من آخر مرة،
/// وصاحب المحل يقدر يبدّله من غير ما يقفل البرنامج.
class StaffSessionCubit extends Cubit<StaffSessionState> {
  final GetStaffSessionUseCase getSession;
  final SetStaffSessionUseCase setSession;
  final VerifyStaffPinUseCase verifyPin;

  StaffSessionCubit({
    required this.getSession,
    required this.setSession,
    required this.verifyPin,
  }) : super(const StaffSessionState());

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    final result = await getSession();
    result.fold(
      (failure) => emit(state.copyWith(loading: false, error: failure.message)),
      (staff) => emit(StaffSessionState(staff: staff)),
    );
  }

  /// هل الموظف الحالي مسموح له بالصلاحية دي؟
  ///
  /// قبل ما الجلسة تتحمل مفيش موظف، وبنسمح: القفل الافتراضي في أول تشغيل
  /// أسوأ من صلاحية زيادة لجزء من الثانية، وصاحب المحل بيتحمّل على طول.
  bool allows(StaffPermission permission) =>
      state.staff?.can(permission) ?? true;

  Future<bool> verify(String staffId, String pin) async {
    final result = await verifyPin(
      VerifyStaffPinParams(staffId: staffId, pin: pin),
    );
    return result.fold((_) => false, (ok) => ok);
  }

  Future<bool> switchTo(String staffId) async {
    final result = await setSession(staffId);
    if (result.isLeft()) {
      result.fold(
        (failure) => emit(state.copyWith(error: failure.message)),
        (_) {},
      );
      return false;
    }
    await load();
    return true;
  }
}
