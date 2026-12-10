import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';

import '../entities/purchase.dart';
import '../entities/supplier.dart';
import '../entities/supplier_statement.dart';
import '../repositories/purchases_repository.dart';

class GetSuppliersUseCase extends NoParamsUseCase<List<Supplier>> {
  final PurchasesRepository repository;
  GetSuppliersUseCase(this.repository);
  @override
  Future<Either<Failure, List<Supplier>>> call() => repository.suppliers();
}

/// حفظ مورد: لو معاه id بيعدّل، ولو من غير id بيضيف جديد.
class SaveSupplierParams extends Equatable {
  const SaveSupplierParams({
    required this.name,
    this.id,
    this.phone,
    this.notes,
  });

  final String? id;
  final String name;
  final String? phone;
  final String? notes;

  @override
  List<Object?> get props => [id, name, phone, notes];
}

class SaveSupplierUseCase extends ParamsUseCase<Supplier, SaveSupplierParams> {
  final PurchasesRepository repository;
  SaveSupplierUseCase(this.repository);
  @override
  Future<Either<Failure, Supplier>> call(SaveSupplierParams params) {
    if (params.id == null) {
      return repository.createSupplier(
        name: params.name,
        phone: params.phone,
        notes: params.notes,
      );
    }
    return repository.updateSupplier(
      id: params.id!,
      name: params.name,
      phone: params.phone,
      notes: params.notes,
    );
  }
}

class GetPurchasesUseCase extends NoParamsUseCase<List<Purchase>> {
  final PurchasesRepository repository;
  GetPurchasesUseCase(this.repository);
  @override
  Future<Either<Failure, List<Purchase>>> call() => repository.purchases();
}

class CreatePurchaseParams extends Equatable {
  const CreatePurchaseParams({
    required this.supplierId,
    required this.lines,
    required this.paidAmount,
    required this.paymentMethod,
    this.notes,
  });

  final String supplierId;
  final List<PurchaseDraftLine> lines;
  final double paidAmount;
  final String paymentMethod;
  final String? notes;

  @override
  List<Object?> get props => [
        supplierId,
        lines,
        paidAmount,
        paymentMethod,
        notes,
      ];
}

class CreatePurchaseUseCase
    extends ParamsUseCase<Purchase, CreatePurchaseParams> {
  final PurchasesRepository repository;
  CreatePurchaseUseCase(this.repository);
  @override
  Future<Either<Failure, Purchase>> call(CreatePurchaseParams params) =>
      repository.createPurchase(
        supplierId: params.supplierId,
        lines: params.lines,
        paidAmount: params.paidAmount,
        paymentMethod: params.paymentMethod,
        notes: params.notes,
      );
}

class PaySupplierParams extends Equatable {
  const PaySupplierParams({
    required this.supplierId,
    required this.amount,
    this.notes,
  });

  final String supplierId;
  final double amount;
  final String? notes;

  @override
  List<Object?> get props => [supplierId, amount, notes];
}

class PaySupplierUseCase extends ParamsUseCase<Supplier, PaySupplierParams> {
  final PurchasesRepository repository;
  PaySupplierUseCase(this.repository);
  @override
  Future<Either<Failure, Supplier>> call(PaySupplierParams params) =>
      repository.paySupplier(
        supplierId: params.supplierId,
        amount: params.amount,
        notes: params.notes,
      );
}

class TotalSupplierDebtUseCase extends NoParamsUseCase<double> {
  final PurchasesRepository repository;
  TotalSupplierDebtUseCase(this.repository);
  @override
  Future<Either<Failure, double>> call() => repository.totalSupplierDebt();
}

class GetSupplierStatementUseCase
    extends ParamsUseCase<SupplierStatement, String> {
  final PurchasesRepository repository;
  GetSupplierStatementUseCase(this.repository);
  @override
  Future<Either<Failure, SupplierStatement>> call(String supplierId) =>
      repository.supplierStatement(supplierId);
}
