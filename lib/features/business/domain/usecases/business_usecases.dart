import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:baseet/core/error/failures.dart';
import 'package:baseet/core/usecase/usecase.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';

import '../entities/business_data.dart';
import '../repositories/business_repository.dart';

class LoadBusinessUseCase extends NoParamsUseCase<BusinessData> {
  final BusinessRepository repository;
  LoadBusinessUseCase(this.repository);
  @override
  Future<Either<Failure, BusinessData>> call() => repository.load();
}

class SaveProductParams extends Equatable {
  final ProductEntity product;
  const SaveProductParams(this.product);
  @override
  List<Object?> get props => [product];
}

class SaveProductUseCase extends ParamsUseCase<void, SaveProductParams> {
  final BusinessRepository repository;
  SaveProductUseCase(this.repository);
  @override
  Future<Either<Failure, void>> call(SaveProductParams params) async {
    final p = params.product;
    if (p.name.trim().isEmpty ||
        !p.sellPrice.isFinite ||
        p.sellPrice < 0 ||
        !p.buyPrice.isFinite ||
        p.buyPrice < 0 ||
        p.stockQuantity < 0) {
      return const Left(
        ValidationFailure(message: 'validation.invalid_product'),
      );
    }
    return repository.saveProduct(p);
  }
}

class StoreInfoParams extends Equatable {
  final String name;
  final String phone;
  final String address;
  const StoreInfoParams({
    required this.name,
    this.phone = '',
    this.address = '',
  });
  @override
  List<Object?> get props => [name, phone, address];
}

class SaveStoreInfoUseCase extends ParamsUseCase<void, StoreInfoParams> {
  final BusinessRepository repository;
  SaveStoreInfoUseCase(this.repository);
  @override
  Future<Either<Failure, void>> call(StoreInfoParams params) async {
    final name = params.name.trim();
    if (name.isEmpty || name.length > 100) {
      return const Left(ValidationFailure(message: 'simple.store_required'));
    }
    if (params.phone.trim().length > 30 || params.address.trim().length > 160) {
      return const Left(
        ValidationFailure(message: 'validation.invalid_store_info'),
      );
    }
    return repository.saveStoreInfo(
      name: name,
      phone: params.phone.trim(),
      address: params.address.trim(),
    );
  }
}
