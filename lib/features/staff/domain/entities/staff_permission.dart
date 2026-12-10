/// الصلاحيات اللي بتتحكم في اللي الموظف يقدر يعمله.
///
/// كل صلاحية مربوطة بشاشة أو أكشن واحد واضح، عشان صاحب المحل يختار بالمعنى
/// مش بمصطلح تقني: «يبيع»، «يعدّل سعر»، «يعمل مرتجع»...
enum StaffPermission {
  sell('staff.perm_sell'),
  priceOverride('staff.perm_price_override'),
  returns('staff.perm_returns'),
  purchases('staff.perm_purchases'),
  inventory('staff.perm_inventory'),
  debts('staff.perm_debts'),
  reports('staff.perm_reports'),
  shifts('staff.perm_shifts'),
  staff('staff.perm_staff'),
  settings('staff.perm_settings'),
  audit('staff.perm_audit'),
  dataManagement('staff.perm_data_management');

  const StaffPermission(this.labelKey);

  /// مفتاح الترجمة اللي بيتعرض في شاشة الموظفين.
  final String labelKey;

  static StaffPermission? fromName(String? name) {
    for (final permission in values) {
      if (permission.name == name) return permission;
    }
    return null;
  }

  /// من نص مخزّن في قاعدة البيانات: «sell,returns,...».
  static Set<StaffPermission> parseSet(String? stored) {
    final result = <StaffPermission>{};
    if (stored == null) return result;
    for (final part in stored.split(',')) {
      final permission = fromName(part.trim());
      if (permission != null) result.add(permission);
    }
    return result;
  }

  static String encodeSet(Set<StaffPermission> permissions) {
    final names = permissions.map((permission) => permission.name).toList()
      ..sort();
    return names.join(',');
  }
}
