import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/staff_draft.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/usecases/staff_usecases.dart';

enum StaffStatus { initial, loading, ready, saving, error }

class StaffState extends Equatable {
  final StaffStatus status;
  final List<StaffMember> staff;
  final String? error;
  final String? savedId;

  const StaffState({
    this.status = StaffStatus.initial,
    this.staff = const [],
    this.error,
    this.savedId,
  });

  StaffState copyWith({
    StaffStatus? status,
    List<StaffMember>? staff,
    String? error,
    String? savedId,
    bool clearError = false,
    bool clearSaved = false,
  }) {
    return StaffState(
      status: status ?? this.status,
      staff: staff ?? this.staff,
      error: clearError ? null : (error ?? this.error),
      savedId: clearSaved ? null : (savedId ?? this.savedId),
    );
  }

  @override
  List<Object?> get props => [status, staff, error, savedId];
}

class StaffCubit extends Cubit<StaffState> {
  final GetStaffUseCase getStaff;
  final SaveStaffUseCase saveStaff;
  final DeleteStaffUseCase deleteStaff;

  StaffCubit({
    required this.getStaff,
    required this.saveStaff,
    required this.deleteStaff,
  }) : super(const StaffState());

  Future<void> load() async {
    emit(state.copyWith(status: StaffStatus.loading, clearError: true));
    final result = await getStaff();
    result.fold(
      (failure) => emit(
        state.copyWith(status: StaffStatus.error, error: failure.message),
      ),
      (list) => emit(state.copyWith(status: StaffStatus.ready, staff: list)),
    );
  }

  Future<bool> save(StaffDraft draft) async {
    emit(state.copyWith(status: StaffStatus.saving, clearError: true));
    final result = await saveStaff(draft);
    var ok = false;
    result.fold(
      (failure) => emit(
        state.copyWith(status: StaffStatus.error, error: failure.message),
      ),
      (member) {
        ok = true;
        emit(
          state.copyWith(
            status: StaffStatus.ready,
            savedId: member.id,
            staff: _replace(member),
          ),
        );
      },
    );
    return ok;
  }

  Future<bool> remove(String id) async {
    emit(state.copyWith(status: StaffStatus.saving, clearError: true));
    final result = await deleteStaff(id);
    var ok = false;
    result.fold(
      (failure) => emit(
        state.copyWith(status: StaffStatus.error, error: failure.message),
      ),
      (_) {
        ok = true;
        emit(
          state.copyWith(
            status: StaffStatus.ready,
            staff: state.staff.where((member) => member.id != id).toList(),
          ),
        );
      },
    );
    return ok;
  }

  List<StaffMember> _replace(StaffMember member) {
    final list = List<StaffMember>.from(state.staff);
    final index = list.indexWhere((item) => item.id == member.id);
    if (index == -1) {
      list.add(member);
    } else {
      list[index] = member;
    }
    list.sort((a, b) {
      if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return list;
  }
}
