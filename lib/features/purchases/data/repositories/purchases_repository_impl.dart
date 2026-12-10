import 'package:dartz/dartz.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/error/repository_call.dart';

import '../../domain/entities/purchase.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/repositories/purchases_repository.dart';
import '../datasources/purchases_local_datasource.dart';
import '../../domain/entities/supplier_statement.dart';

class PurchasesRepositoryImpl implements PurchasesRepository {
  final PurchasesLocalDataSource source;
  PurchasesRepositoryImpl(this.source);

  @override
  Future<Either<Failure, List<Supplier>>> suppliers() =>
      repositoryCall(source.suppliers);

  @override
  Future<Either<Failure, Supplier>> createSupplier({
    required String name,
    String? phone,
    String? notes,
  }) =>
      repositoryCall(
        () => source.createSupplier(name: name, phone: phone, notes: notes),
      );

  @override
  Future<Either<Failure, Supplier>> updateSupplier({
    required String id,
    required String name,
    String? phone,
    String? notes,
  }) =>
      repositoryCall(
        () => source.updateSupplier(
            id: id, name: name, phone: phone, notes: notes),
      );

  @override
  Future<Either<Failure, List<Purchase>>> purchases({int limit = 100}) =>
      repositoryCall(() => source.purchases(limit: limit));

  @override
  Future<Either<Failure, Purchase>> createPurchase({
    required String supplierId,
    required List<PurchaseDraftLine> lines,
    required double paidAmount,
    required String paymentMethod,
    String? notes,
  }) =>
      repositoryCall(
        () => source.createPurchase(
          supplierId: supplierId,
          lines: lines,
          paidAmount: paidAmount,
          paymentMethod: paymentMethod,
          notes: notes,
        ),
      );

  @override
  Future<Either<Failure, Supplier>> paySupplier({
    required String supplierId,
    required double amount,
    String? notes,
  }) =>
      repositoryCall(
        () => source.paySupplier(
          supplierId: supplierId,
          amount: amount,
          notes: notes,
        ),
      );

  @override
  Future<Either<Failure, double>> totalSupplierDebt() =>
      repositoryCall(source.totalSupplierDebt);

  @override
  Future<Either<Failure, SupplierStatement>> supplierStatement(
    String supplierId,
  ) =>
      repositoryCall(() => source.supplierStatement(supplierId));
}
