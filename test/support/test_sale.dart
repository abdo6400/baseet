import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// وردية مفتوحة للاختبارات: البيع بقى لازم يكون جوه وردية، فكل اختبار
/// بيفتح وردية وهمية الأول وبيبيع عليها.
const String testShiftId = 'shift_test';
const String testStaffId = 'staff_owner';
const String testStaffName = 'المدير';

Future<void> openTestShift(DatabaseExecutor db) async {
  await db.insert(
      'shifts',
      {
        'id': testShiftId,
        'staffId': testStaffId,
        'staffName': testStaffName,
        'openedAt': '2026-10-17T08:00:00.000',
        'openingCash': 0,
        'status': 'open',
      },
      conflictAlgorithm: ConflictAlgorithm.replace);
}

/// نفس باراميترات البيع، بس بالوردية والموظف مضبوطين.
ProcessCheckoutParams saleParams({
  required List<CartItemEntity> items,
  required PaymentMethod paymentMethod,
  double paidAmount = 0,
  String? customerId,
  String? customerName,
  String? notes,
  String? receiptPath,
}) =>
    ProcessCheckoutParams(
      items: items,
      paymentMethod: paymentMethod,
      paidAmount: paidAmount,
      customerId: customerId,
      customerName: customerName,
      notes: notes,
      receiptPath: receiptPath,
      shiftId: testShiftId,
      staffId: testStaffId,
      staffName: testStaffName,
    );
