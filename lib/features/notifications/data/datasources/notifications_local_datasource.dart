import 'package:baseet/core/database/app_database.dart';
import 'package:sqflite/sqflite.dart';
import 'package:baseet/core/services/operation_context.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notifications_refresh.dart';

/// بيقرأ ويكتب الإشعارات في قاعدة البيانات، وبيولّد الإشعارات الجديدة
/// من البيانات الحقيقية: المخزون، المديونيات، ومبيعات اليوم.
class NotificationsLocalDataSource {
  final AppDatabase database;
  final OperationContext clock;
  NotificationsLocalDataSource(this.database, this.clock);

  /// بيولّد الناقص ويرجع القائمة كاملة (الأحدث الأول)، ومعاها الجديد بس.
  Future<NotificationsRefresh> refresh() async {
    final db = await database.database;
    final now = clock.now();
    final day = _dayKey(now);
    final week = _weekKey(now);
    final created = <AppNotification>[];

    // 1) منتجات قربت تخلص
    final lowStock = await db.query(
      'products',
      where: 'stockQuantity <= minStockLimit',
      orderBy: 'stockQuantity ASC',
      limit: 20,
    );
    for (final row in lowStock) {
      final name = row['name'] as String;
      final quantity = row['stockQuantity'] as int;
      final inserted = await _insert(
        db,
        kind: 'low_stock',
        title: 'المنتج قرب يخلص',
        body: '$name — فاضل $quantity فقط',
        severity: quantity <= 0 ? 'danger' : 'warning',
        dedupeKey: 'low_stock:${row['id']}:$day',
        now: now,
      );
      if (inserted != null) created.add(inserted);
    }

    // 2) عملاء عليهم مديونية (تذكير مرة كل أسبوع)
    final debtors = await db.query(
      'customers',
      where: 'totalDebt > 0',
      orderBy: 'totalDebt DESC',
      limit: 20,
    );
    for (final row in debtors) {
      final amount = (row['totalDebt'] as num).toDouble();
      final inserted = await _insert(
        db,
        kind: 'debt',
        title: 'عميل عليه مديونية',
        body: '${row['name']} — ${amount.toStringAsFixed(2)} ج.م',
        severity: 'warning',
        dedupeKey: 'debt:${row['id']}:$week',
        now: now,
      );
      if (inserted != null) created.add(inserted);
    }

    // 3) ملخص مبيعات اليوم (مرة واحدة في اليوم، ولو فيه مبيعات)
    final totals = (await db.rawQuery(
      'SELECT COUNT(*) AS count, COALESCE(SUM(totalAmount),0) AS total '
      'FROM orders WHERE createdAt >= ? AND createdAt < ?',
      [
        DateTime(now.year, now.month, now.day).toIso8601String(),
        DateTime(now.year, now.month, now.day + 1).toIso8601String(),
      ],
    ))
        .single;
    final count = totals['count'] as int;
    if (count > 0) {
      final total = (totals['total'] as num).toDouble();
      final inserted = await _insert(
        db,
        kind: 'daily_summary',
        title: 'مبيعات النهاردة',
        body: '$count فاتورة بإجمالي ${total.toStringAsFixed(2)} ج.م',
        severity: 'info',
        dedupeKey: 'daily:$day',
        now: now,
      );
      if (inserted != null) created.add(inserted);
    }

    return NotificationsRefresh(items: await list(), created: created);
  }

  Future<List<AppNotification>> list() async {
    final db = await database.database;
    final rows = await db.query(
      'notifications',
      orderBy: 'createdAt DESC',
      limit: 100,
    );
    return rows.map(_fromMap).toList();
  }

  Future<void> markRead(String id) async {
    final db = await database.database;
    await db.update(
      'notifications',
      {'readAt': clock.now().toIso8601String()},
      where: 'id = ? AND readAt IS NULL',
      whereArgs: [id],
    );
  }

  Future<void> markAllRead() async {
    final db = await database.database;
    await db.update(
        'notifications',
        {
          'readAt': clock.now().toIso8601String(),
        },
        where: 'readAt IS NULL');
  }

  /// الإشعار اللي ليه نفس المفتاح مش بيتكرر.
  /// بترجع الإشعار لو اتكتب جديد، أو null لو كان موجود قبل كده.
  Future<AppNotification?> _insert(
    Database db, {
    required String kind,
    required String title,
    required String body,
    required String severity,
    required String dedupeKey,
    required DateTime now,
  }) async {
    final notification = AppNotification(
      id: clock.newId('ntf'),
      kind: kind,
      title: title,
      body: body,
      severity: severity,
      createdAt: now,
    );
    final rowId = await db.insert(
        'notifications',
        {
          'id': notification.id,
          'kind': kind,
          'title': title,
          'body': body,
          'severity': severity,
          'dedupeKey': dedupeKey,
          'createdAt': now.toIso8601String(),
          'readAt': null,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore);
    // sqflite بترجع صفر لو الصف اتجاهل بسبب التكرار.
    return rowId == 0 ? null : notification;
  }

  AppNotification _fromMap(Map<String, Object?> row) => AppNotification(
        id: row['id'] as String,
        kind: row['kind'] as String,
        title: row['title'] as String,
        body: row['body'] as String,
        severity: row['severity'] as String,
        createdAt: DateTime.parse(row['createdAt'] as String),
        readAt: row['readAt'] == null
            ? null
            : DateTime.parse(row['readAt'] as String),
      );

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// رقم الأسبوع في السنة، عشان تذكير المديونية ميتكررش كل يوم.
  static String _weekKey(DateTime d) {
    final firstDay = DateTime(d.year, 1, 1);
    final week =
        ((d.difference(firstDay).inDays + firstDay.weekday) / 7).ceil();
    return '${d.year}-W$week';
  }
}
