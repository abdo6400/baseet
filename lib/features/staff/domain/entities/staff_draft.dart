import 'package:equatable/equatable.dart';

import 'staff_permission.dart';
import 'staff_role.dart';

/// البيانات اللي جاية من شاشة الموظف قبل الحفظ.
///
/// [pin] فارغ (null) معناه: سيب الرقم السري زي ما هو. نص فاضي ('') معناه:
/// شيل الرقم السري. أي حاجة تانية لازم تكون ٤ لـ ٦ أرقام.
class StaffDraft extends Equatable {
  final String? id;
  final String name;
  final StaffRole role;
  final Set<StaffPermission> permissions;
  final String? pin;
  final String? phone;
  final bool isActive;

  const StaffDraft({
    this.id,
    required this.name,
    required this.role,
    this.permissions = const {},
    this.pin,
    this.phone,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        role,
        permissions,
        pin,
        phone,
        isActive,
      ];
}
