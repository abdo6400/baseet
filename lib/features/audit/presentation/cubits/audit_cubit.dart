import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/audit_entry.dart';
import '../../domain/usecases/get_audit_entries_usecase.dart';

enum AuditStatus { initial, loading, ready, error }

class AuditState extends Equatable {
  final AuditStatus status;
  final List<AuditEntry> entries;
  final DateTime? from;
  final DateTime? to;
  final String? staffId;
  final String? error;

  const AuditState({
    this.status = AuditStatus.initial,
    this.entries = const [],
    this.from,
    this.to,
    this.staffId,
    this.error,
  });

  AuditState copyWith({
    AuditStatus? status,
    List<AuditEntry>? entries,
    DateTime? from,
    DateTime? to,
    String? staffId,
    bool clearStaff = false,
    String? error,
    bool clearError = false,
  }) {
    return AuditState(
      status: status ?? this.status,
      entries: entries ?? this.entries,
      from: from ?? this.from,
      to: to ?? this.to,
      staffId: clearStaff ? null : (staffId ?? this.staffId),
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, entries, from, to, staffId, error];
}

/// سجل التدقيق: قراءة بس. كل عملية في البرنامج بتسيب سطر هنا.
class AuditCubit extends Cubit<AuditState> {
  final GetAuditEntriesUseCase getEntries;
  AuditCubit(this.getEntries) : super(const AuditState());

  Future<void> load({DateTime? from, DateTime? to, String? staffId}) async {
    emit(
      AuditState(
        status: AuditStatus.loading,
        entries: state.entries,
        from: from,
        to: to,
        staffId: staffId,
      ),
    );
    final result = await getEntries(
      AuditQuery(from: from, to: to, staffId: staffId),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(status: AuditStatus.error, error: failure.message),
      ),
      (entries) => emit(
        state.copyWith(
          status: AuditStatus.ready,
          entries: entries,
          clearError: true,
        ),
      ),
    );
  }
}
