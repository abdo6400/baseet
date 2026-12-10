import 'package:baseet/core/database/app_database.dart';

import '../../domain/entities/stock_movement.dart';

/// قراءة سجل حركة المخزون.
class StockMovementsLocalDataSource {
  final AppDatabase database;
  StockMovementsLocalDataSource(this.database);

  Future<List<StockMovement>> list({String? productId, int limit = 200}) async {
    final db = await database.database;
    final rows = await db.query(
      'stock_movements',
      where: productId == null ? null : 'productId = ?',
      whereArgs: productId == null ? null : [productId],
      orderBy: 'createdAt DESC, rowid DESC',
      limit: limit,
    );
    return [
      for (final row in rows)
        StockMovement(
          id: row['id'] as String,
          productId: row['productId'] as String,
          productName: row['productName'] as String,
          quantity: row['quantity'] as int,
          balanceAfter: row['balanceAfter'] as int,
          reason: row['reason'] as String,
          referenceId: row['referenceId'] as String,
          referenceNumber: row['referenceNumber'] as String,
          createdAt: DateTime.parse(row['createdAt'] as String),
          note: row['note'] as String?,
        ),
    ];
  }
}
