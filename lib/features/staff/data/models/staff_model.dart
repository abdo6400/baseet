import '../../domain/entities/staff_member.dart';
import '../../domain/entities/staff_permission.dart';
import '../../domain/entities/staff_role.dart';

class StaffModel extends StaffMember {
  const StaffModel({
    required super.id,
    required super.name,
    required super.role,
    super.permissions,
    super.isActive,
    super.hasPin,
    super.phone,
    required super.createdAt,
  });

  factory StaffModel.fromMap(Map<String, Object?> map) {
    return StaffModel(
      id: map['id'] as String,
      name: map['name'] as String,
      role: StaffRole.fromName(map['role'] as String?),
      permissions: StaffPermission.parseSet(map['permissions'] as String?),
      isActive: (map['isActive'] as int? ?? 1) == 1,
      hasPin: (map['pinHash'] as String?)?.isNotEmpty ?? false,
      phone: map['phone'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  static Map<String, Object?> toMap(
    StaffMember member, {
    required String? pinHash,
    required String? pinSalt,
    bool keepPin = false,
    String? existingPinHash,
    String? existingPinSalt,
  }) {
    return {
      'id': member.id,
      'name': member.name,
      'role': member.role.name,
      'permissions': StaffPermission.encodeSet(member.permissions),
      'pinHash': keepPin ? existingPinHash : pinHash,
      'pinSalt': keepPin ? existingPinSalt : pinSalt,
      'isActive': member.isActive ? 1 : 0,
      'phone': member.phone,
      'createdAt': member.createdAt.toIso8601String(),
    };
  }
}
