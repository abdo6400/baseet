import 'package:sqflite/sqflite.dart';

/// بيلزق الوردية المفتوحة والموظف الشغال على مستند اتحفظ للتو.
///
/// المرتجعات وسندات القبض بتتحفظ من شاشات مش بتعرف حاجة عن الوردية،
/// ولو المستند طلع من غير وردية الدرج بتاع الوردية هيطلع ناقص. الفانكشن دي
/// بتقرا الوردية المفتوحة والموظف الحالي جوه نفس المعاملة وبتحطهم على السطر.
Future<void> tagWithOpenShift(
  DatabaseExecutor txn,
  String table,
  String id,
) async {
  final shifts = await txn.query(
    'shifts',
    columns: ['id', 'staffId', 'staffName'],
    where: "status = 'open'",
    orderBy: 'openedAt DESC',
    limit: 1,
  );
  final shiftId = shifts.isEmpty ? null : shifts.single['id'] as String?;
  String? staffId = shifts.isEmpty ? null : shifts.single['staffId'] as String?;
  String? staffName = shifts.isEmpty
      ? null
      : shifts.single['staffName'] as String?;

  // الموظف اللي على الجهاز دلوقتي أدق من اللي فتح الوردية.
  final session = await txn.query(
    'store_settings',
    where: 'key = ?',
    whereArgs: ['activeStaffId'],
    limit: 1,
  );
  final activeId = session.isEmpty ? null : session.single['value'] as String?;
  if (activeId != null && activeId.isNotEmpty) {
    final staffRows = await txn.query(
      'staff',
      columns: ['id', 'name'],
      where: 'id = ? AND isActive = 1',
      whereArgs: [activeId],
      limit: 1,
    );
    if (staffRows.isNotEmpty) {
      staffId = staffRows.single['id'] as String?;
      staffName = staffRows.single['name'] as String?;
    }
  }

  final values = <String, Object?>{
    'shiftId': shiftId,
    'staffId': staffId,
    'staffName': staffName,
  };
  // بعض الجداول مفيهاش عمود اسم الموظف (سندات القبض مثلًا)، فبنكتب
  // الأعمدة الموجودة بس بدل ما الاستعلام يقع.
  final columns = (await txn.rawQuery('PRAGMA table_info($table)'))
      .map((row) => row['name'] as String)
      .toSet();
  values.removeWhere((key, _) => !columns.contains(key));
  if (values.isEmpty) return;
  await txn.update(table, values, where: 'id = ?', whereArgs: [id]);
}
