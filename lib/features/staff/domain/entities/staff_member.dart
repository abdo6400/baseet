import 'package:equatable/equatable.dart';

import 'staff_permission.dart';
import 'staff_role.dart';

/// موظف في المحل: اسمه، دوره، وصلاحياته.
///
/// الرقم السري مش مخزّن هنا أبدًا — الحفظ بيتم في البيانات كـ hash،
/// والكيان بيعرف بس هل للموظف رقم سري ولا لأ.
class StaffMember extends Equatable {
  final String id;
  final String name;
  final StaffRole role;
  final Set<StaffPermission> permissions;
  final bool isActive;
  final bool hasPin;
  final String? phone;
  final DateTime createdAt;

  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    this.permissions = const {},
    this.isActive = true,
    this.hasPin = false,
    this.phone,
    required this.createdAt,
  });

  bool get isOwner => role.hasEverything;

  /// هل الموظف يقدر يعمل الحاجة دي؟ صاحب المحل دايمًا يقدر.
  bool can(StaffPermission permission) =>
      isActive && (isOwner || permissions.contains(permission));

  StaffMember copyWith({
    String? name,
    StaffRole? role,
    Set<StaffPermission>? permissions,
    bool? isActive,
    bool? hasPin,
    String? phone,
  }) {
    return StaffMember(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      isActive: isActive ?? this.isActive,
      hasPin: hasPin ?? this.hasPin,
      phone: phone ?? this.phone,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        role,
        permissions,
        isActive,
        hasPin,
        phone,
        createdAt,
      ];
}
