/// المورد اللي بنشتري منه: اسمه وتليفونه، وفاضل له كام عندنا.
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.totalDebt,
    required this.createdAt,
    this.phone,
    this.notes,
  });

  final String id;
  final String name;

  /// اللي لسه علينا له (مشتريات آجلة ناقص اللي اتدفع).
  final double totalDebt;
  final DateTime createdAt;
  final String? phone;
  final String? notes;
}
