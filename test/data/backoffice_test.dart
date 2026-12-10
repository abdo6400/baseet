import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/core/services/operation_context.dart';
import 'package:baseet/features/audit/data/datasources/audit_local_datasource.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';
import 'package:baseet/features/pos/data/datasources/pos_local_datasource.dart';
import 'package:baseet/features/pos/data/repositories/pos_repository_impl.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/usecases/process_checkout_usecase.dart';
import 'package:baseet/features/reports/data/datasources/reports_local_datasource.dart';
import 'package:baseet/features/returns/data/datasources/returns_local_datasource.dart';
import 'package:baseet/features/shifts/data/datasources/shift_local_datasource.dart';
import 'package:baseet/features/shifts/domain/entities/shift.dart';
import 'package:baseet/features/staff/data/datasources/staff_local_datasource.dart';
import 'package:baseet/features/staff/domain/entities/staff_draft.dart';
import 'package:baseet/features/staff/domain/entities/staff_permission.dart';
import 'package:baseet/features/staff/domain/entities/staff_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../domain/checkout_test.dart' show product;

/// نفس الوقت الثابت، بس كل مستند بياخد id جديد.
class SequencedContext implements OperationContext {
  int _counter = 0;
  @override
  DateTime now() => DateTime(2026, 10, 17, 12);
  @override
  String newId(String prefix) => '${prefix}_${++_counter}';
}

/// الورديات والموظفين وسجل التدقيق وتقرير آخر اليوم: الحلقات الكاملة
/// اللي صاحب المحل بيعتمد عليها في قفل اليوم.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late SequencedContext context;
  late MutableActorContext actors;
  late ShiftLocalDataSource shifts;
  late StaffLocalDataSource staff;
  late AuditLocalDataSource audit;
  late ProcessCheckoutUseCase checkout;
  late ReturnsLocalDataSource returns;
  late ReportsLocalDataSourceImpl reports;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    context = SequencedContext();
    actors = MutableActorContext();
    final recorder = AuditRecorder(context, actors);
    shifts = ShiftLocalDataSource(database, context, recorder);
    staff = StaffLocalDataSource(database, context, actors);
    audit = AuditLocalDataSource(database);
    checkout = ProcessCheckoutUseCase(
      PosRepositoryImpl(
        PosLocalDataSourceImpl(
          database: database,
          context: context,
          audit: recorder,
        ),
      ),
      context,
    );
    returns = ReturnsLocalDataSource(database, context);
    reports = ReportsLocalDataSourceImpl(
      database: database,
      context: context,
      shifts: shifts,
    );

    await db.insert('categories', {
      'id': 'c1',
      'name': 'Food',
      'iconName': 'grid',
    });
    await db.insert('products', {
      'id': 'p1',
      'name': 'Milk',
      'barcode': '123',
      'categoryId': 'c1',
      'categoryName': 'Food',
      'buyPrice': 3,
      'sellPrice': 10,
      'stockQuantity': 20,
    });
    await db.insert('customers', {
      'id': 'customer',
      'name': 'Customer',
      'phone': '123',
      'totalDebt': 0,
      'creditLimit': 500,
      'status': 'regular',
    });
  });

  tearDown(() async => db.close());

  Future<String> openShift({double openingCash = 100}) async {
    actors.setActor(const Actor(id: 'staff_owner', name: 'المدير'));
    final shift = await shifts.open(
      staffId: 'staff_owner',
      staffName: 'المدير',
      openingCash: openingCash,
    );
    return shift.id;
  }

  test('الوردية بتفتح واحدة بس، والدرج بيتقفل على الفرق الحقيقي', () async {
    final shiftId = await openShift(openingCash: 100);

    await expectLater(
      shifts.open(staffId: 'staff_owner', staffName: 'المدير', openingCash: 0),
      throwsA(isA<ValidationException>()),
    );

    // 3 حبات كاش = 30، ودفعة على الحساب 5 من أصل 20 آجل.
    await checkout(
      ProcessCheckoutParams(
        items: [CartItemEntity(product: product, quantity: 3)],
        paymentMethod: PaymentMethod.cash,
        shiftId: shiftId,
        staffId: 'staff_owner',
        staffName: 'المدير',
      ),
    );
    await checkout(
      ProcessCheckoutParams(
        items: [CartItemEntity(product: product, quantity: 2)],
        paymentMethod: PaymentMethod.debt,
        paidAmount: 5,
        customerId: 'customer',
        customerName: 'Customer',
        shiftId: shiftId,
        staffId: 'staff_owner',
        staffName: 'المدير',
      ),
    );

    final totals = await shifts.totals(shiftId);
    expect(totals.invoiceCount, 2);
    expect(totals.cashSales, 30);
    expect(totals.downPayments, 5);
    expect(totals.creditSales, 15);
    // الدرج: 100 بداية + 30 كاش + 5 مقدمة = 135.
    expect(totals.expectedCash(100), 135);

    final closed = await shifts.close(
      shiftId: shiftId,
      countedCash: 130,
      closedById: 'staff_owner',
      closedByName: 'المدير',
    );
    expect(closed.expectedCash, 135);
    expect(closed.countedCash, 130);
    expect(closed.difference, -5);
    expect(closed.status, ShiftStatus.closed);
    expect(await shifts.current(), isNull);
  });

  test('بيع في وردية مقفولة بيترفض من طبقة البيانات', () async {
    final shiftId = await openShift();
    await shifts.close(
      shiftId: shiftId,
      countedCash: 100,
      closedById: 'staff_owner',
      closedByName: 'المدير',
    );

    final sale = await checkout(
      ProcessCheckoutParams(
        items: [CartItemEntity(product: product, quantity: 1)],
        paymentMethod: PaymentMethod.cash,
        shiftId: shiftId,
        staffId: 'staff_owner',
        staffName: 'المدير',
      ),
    );
    expect(sale.isLeft(), isTrue);
    expect(await db.query('orders'), isEmpty);
  });

  test('الموظفين: صلاحيات الدور، الرقم السري، وحماية آخر صاحب محل', () async {
    final owner = await staff.session();
    expect(owner?.role, StaffRole.owner);
    expect(owner?.can(StaffPermission.settings), isTrue);

    final cashier = await staff.save(
      const StaffDraft(
        name: 'سارة',
        role: StaffRole.cashier,
        permissions: {
          StaffPermission.sell,
          StaffPermission.debts,
          StaffPermission.shifts,
        },
        pin: '1234',
      ),
    );
    expect(cashier.hasPin, isTrue);
    expect(cashier.can(StaffPermission.sell), isTrue);
    expect(cashier.can(StaffPermission.reports), isFalse);
    // الرقم السري بيتخزن hash مش نص.
    final row = (await db.query(
      'staff',
      where: 'id = ?',
      whereArgs: [cashier.id],
    ))
        .single;
    expect(row['pinHash'], isNot('1234'));

    expect(await staff.verifyPin(staffId: cashier.id, pin: '1234'), isTrue);
    expect(await staff.verifyPin(staffId: cashier.id, pin: '9999'), isFalse);

    // صاحب المحل الوحيد مش بيتشال.
    await expectLater(
      staff.delete('staff_owner'),
      throwsA(isA<ValidationException>()),
    );
    // الموظف الشغال على الجهاز مش بيتشال من تحت إيده.
    await staff.setSession(cashier.id);
    expect((await staff.session())?.id, cashier.id);
    await expectLater(
      staff.delete(cashier.id),
      throwsA(isA<ValidationException>()),
    );
    // وبعد ما يتبدّل، بيتشال عادي.
    await staff.setSession('staff_owner');
    await staff.delete(cashier.id);
    expect((await staff.list()).length, 1);
  });

  test('كل عملية بيع بتتسجل في سجل التدقيق باسم اللي باع', () async {
    final shiftId = await openShift();
    await checkout(
      ProcessCheckoutParams(
        items: [CartItemEntity(product: product, quantity: 2, customPrice: 8)],
        paymentMethod: PaymentMethod.cash,
        shiftId: shiftId,
        staffId: 'staff_owner',
        staffName: 'المدير',
      ),
    );

    final entries = await audit.entries();
    final actions = entries.map((entry) => entry.action).toList();
    expect(actions, contains(AuditAction.sale));
    // السعر اتغيّر من 10 لـ 8، فلازم يبقى له سطر.
    expect(actions, contains(AuditAction.priceOverridden));
    final sale = entries.firstWhere((e) => e.action == AuditAction.sale);
    expect(sale.staffName, 'المدير');
    expect(sale.amount, 16);

    final byStaff = await audit.entries(staffId: 'staff_owner');
    expect(byStaff.length, entries.length);
    final other = await audit.entries(staffId: 'nobody');
    expect(other, isEmpty);
  });

  test('تقرير آخر اليوم بيجمع البيع والمرتجع والوردية ومين باع', () async {
    final shiftId = await openShift(openingCash: 0);
    final cashSale = await checkout(
      ProcessCheckoutParams(
        items: [CartItemEntity(product: product, quantity: 3)],
        paymentMethod: PaymentMethod.cash,
        shiftId: shiftId,
        staffId: 'staff_owner',
        staffName: 'المدير',
      ),
    );
    final order = cashSale.getOrElse(() => throw StateError('sale failed'));
    await checkout(
      ProcessCheckoutParams(
        items: [CartItemEntity(product: product, quantity: 1)],
        paymentMethod: PaymentMethod.debt,
        paidAmount: 4,
        customerId: 'customer',
        customerName: 'Customer',
        shiftId: shiftId,
        staffId: 'staff_owner',
        staffName: 'المدير',
      ),
    );
    await returns.createReturn(
      orderId: order.id,
      quantitiesByProduct: const {'p1': 1},
    );

    final report = await reports.endOfDay(DateTime(2026, 10, 17, 20));
    expect(report.invoiceCount, 2);
    expect(report.salesTotal, 40);
    expect(report.cashSales, 30);
    expect(report.downPayments, 4);
    expect(report.creditSales, 6);
    expect(report.returnCount, 1);
    final shiftTotals = await shifts.totals(shiftId);
    expect(shiftTotals.cashRefunds, 10);
    expect(report.returnsTotal, 10);
    expect(report.cashRefunds, 10);
    expect(report.netSales, 30);
    expect(report.cashMovement, 24);
    // مكسب 3 حبات (21) + مكسب حبة آجلة (7) - مكسب الحبة المرتجعة (7) = 21.
    expect(report.netProfit, 21);
    expect(report.staff.single.staffName, 'المدير');
    expect(report.staff.single.invoiceCount, 2);
    expect(report.staff.single.salesTotal, 40);
    expect(report.shifts.single.shift.staffName, 'المدير');
    expect(report.shifts.single.totals.cashSales, 30);
    expect(report.topProducts.first.productName, 'Milk');
    expect(report.totalDebt, 6);
  });
}
