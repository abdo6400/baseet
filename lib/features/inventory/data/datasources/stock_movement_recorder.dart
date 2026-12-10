import 'package:sqflite/sqflite.dart';
import 'package:baseet/core/services/operation_context.dart';

/// حركة المخزون: كل حبة بتدخل أو بتخرج بتتسجل هنا بالرصيد بعدها،
/// عشان نقدر نراجع أي صنف منين لفين.
class StockMovementRecorder {
  /// بيتنادى جوه نفس معاملة الحركة، بعد ما المخزون يتحدّث،
  /// فـ balanceAfter بيبقى الرصيد الحقيقي بعد الحركة.
  static Future<void> record(
    Transaction txn, {
    required OperationContext clock,
    required String productId,
    required String productName,
    required int quantity,
    required String reason,
    required String referenceId,
    required String referenceNumber,
    String? note,
  }) async {
    final rows = await txn.query(
      'products',
      columns: ['stockQuantity'],
      where: 'id = ?',
      whereArgs: [productId],
      limit: 1,
    );
    final balance = rows.isEmpty ? 0 : rows.single['stockQuantity'] as int;
    await txn.insert('stock_movements', {
      'id': clock.newId('mov'),
      'productId': productId,
      'productName': productName,
      // بالموجب داخل، بالسالب خارج.
      'quantity': quantity,
      'balanceAfter': balance,
      'reason': reason,
      'referenceId': referenceId,
      'referenceNumber': referenceNumber,
      'createdAt': clock.now().toIso8601String(),
      'note': note,
    });
  }
}
