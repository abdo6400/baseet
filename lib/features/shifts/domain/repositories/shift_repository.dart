import 'package:dartz/dartz.dart';

import 'package:baseet/core/error/failures.dart';

import '../entities/shift.dart';

abstract class ShiftRepository {
  /// الوردية المفتوحة دلوقتي على الجهاز، لو فيه.
  Future<Either<Failure, Shift?>> current();

  Future<Either<Failure, Shift>> open({
    required String staffId,
    required String staffName,
    required double openingCash,
  });

  Future<Either<Failure, Shift>> close({
    required String shiftId,
    required double countedCash,
    required String closedById,
    required String closedByName,
    String? notes,
  });

  Future<Either<Failure, List<Shift>>> list({int limit});

  Future<Either<Failure, ShiftTotals>> totals(String shiftId);

  Future<Either<Failure, List<ShiftInvoice>>> invoices(String shiftId);
}
