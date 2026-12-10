import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';

import '../entities/purchase.dart';
import '../entities/supplier.dart';
import '../entities/supplier_statement.dart';

abstract class PurchasesRepository {
  Future<Either<Failure, List<Supplier>>> suppliers();
  Future<Either<Failure, Supplier>> createSupplier({
    required String name,
    String? phone,
    String? notes,
  });
  Future<Either<Failure, Supplier>> updateSupplier({
    required String id,
    required String name,
    String? phone,
    String? notes,
  });
  Future<Either<Failure, List<Purchase>>> purchases({int limit});
  Future<Either<Failure, Purchase>> createPurchase({
    required String supplierId,
    required List<PurchaseDraftLine> lines,
    required double paidAmount,
    required String paymentMethod,
    String? notes,
  });
  Future<Either<Failure, Supplier>> paySupplier({
    required String supplierId,
    required double amount,
    String? notes,
  });
  Future<Either<Failure, double>> totalSupplierDebt();

  Future<Either<Failure, SupplierStatement>> supplierStatement(
    String supplierId,
  );
}
