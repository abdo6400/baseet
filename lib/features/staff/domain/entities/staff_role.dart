import 'staff_permission.dart';

/// دور الموظف. الدور بيحدد الصلاحيات الافتراضية، وبعدها صاحب المحل
/// يقدر يزوّد أو يقلل صلاحية صلاحية.
enum StaffRole {
  owner('staff.role_owner'),
  manager('staff.role_manager'),
  cashier('staff.role_cashier');

  const StaffRole(this.labelKey);

  final String labelKey;

  /// صاحب المحل: كل حاجة، ومش بيتقفل بأي صلاحية.
  bool get hasEverything => this == StaffRole.owner;

  Set<StaffPermission> get defaultPermissions => switch (this) {
        StaffRole.owner => StaffPermission.values.toSet(),
        StaffRole.manager => {
            StaffPermission.sell,
            StaffPermission.priceOverride,
            StaffPermission.returns,
            StaffPermission.purchases,
            StaffPermission.inventory,
            StaffPermission.debts,
            StaffPermission.reports,
            StaffPermission.shifts,
            StaffPermission.settings,
            StaffPermission.audit,
          },
        StaffRole.cashier => {
            StaffPermission.sell,
            StaffPermission.debts,
            StaffPermission.shifts,
          },
      };

  static StaffRole fromName(String? name) {
    for (final role in values) {
      if (role.name == name) return role;
    }
    return StaffRole.cashier;
  }
}
