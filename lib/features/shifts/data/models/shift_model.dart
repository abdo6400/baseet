import '../../domain/entities/shift.dart';

class ShiftModel extends Shift {
  const ShiftModel({
    required super.id,
    required super.staffId,
    required super.staffName,
    required super.openedAt,
    super.closedAt,
    super.openingCash,
    super.countedCash,
    super.expectedCash,
    super.difference,
    super.status,
    super.closedByName,
    super.notes,
  });

  factory ShiftModel.fromMap(Map<String, Object?> map) {
    return ShiftModel(
      id: map['id'] as String,
      staffId: map['staffId'] as String,
      staffName: map['staffName'] as String,
      openedAt: DateTime.parse(map['openedAt'] as String),
      closedAt: map['closedAt'] == null
          ? null
          : DateTime.parse(map['closedAt'] as String),
      openingCash: ((map['openingCash'] as num?) ?? 0).toDouble(),
      countedCash: (map['countedCash'] as num?)?.toDouble(),
      expectedCash: (map['expectedCash'] as num?)?.toDouble(),
      difference: (map['difference'] as num?)?.toDouble(),
      status: (map['status'] as String?) == 'closed'
          ? ShiftStatus.closed
          : ShiftStatus.open,
      closedByName: map['closedByName'] as String?,
      notes: map['notes'] as String?,
    );
  }
}
