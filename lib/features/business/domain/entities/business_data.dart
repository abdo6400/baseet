import 'package:equatable/equatable.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/features/debt_ledger/domain/entities/customer_entity.dart';

class SaleRecord extends Equatable {
  final String id, number, paymentMethod;
  final DateTime date;
  final double total, paid, remaining;

  /// ضريبة الفاتورة ونسبتها (صفر لو الفاتورة قديمة أو الضريبة مقفولة).
  final double tax, taxRate;
  final String? customer;
  final List<SaleLine> lines;

  /// اللي اترجع من الفاتورة دي (مجموع المرتجعات غير الملغية).
  final double refunded;
  const SaleRecord(
      {required this.id,
      required this.number,
      required this.date,
      required this.total,
      required this.paid,
      required this.remaining,
      this.tax = 0,
      this.taxRate = 0,
      required this.paymentMethod,
      this.customer,
      this.lines = const [],
      this.refunded = 0});

  /// عليها مرتجع؟
  bool get hasReturn => refunded > 0;

  /// اترجع منها كل حاجة؟
  bool get fullyReturned => refunded > 0 && refunded >= total - 0.005;
  @override
  List<Object?> get props => [
        id,
        number,
        date,
        total,
        paid,
        remaining,
        tax,
        taxRate,
        paymentMethod,
        customer,
        lines,
        refunded
      ];
}

class SaleLine extends Equatable {
  final String name;
  final int quantity;
  final double price;
  final String productId;
  const SaleLine(this.name, this.quantity, this.price, {this.productId = ''});
  @override
  List<Object?> get props => [name, quantity, price, productId];
}

class BusinessData extends Equatable {
  final String storeName;
  final String storePhone;
  final String storeAddress;
  final double todaySales, totalDebt;
  final int todayInvoices, lowStock;
  final List<ProductEntity> products;
  final List<CustomerEntity> customers;
  final List<SaleRecord> sales;
  const BusinessData(
      {this.storeName = '',
      this.storePhone = '',
      this.storeAddress = '',
      this.todaySales = 0,
      this.totalDebt = 0,
      this.todayInvoices = 0,
      this.lowStock = 0,
      this.products = const [],
      this.customers = const [],
      this.sales = const []});
  @override
  List<Object?> get props => [
        storeName,
        storePhone,
        storeAddress,
        todaySales,
        totalDebt,
        todayInvoices,
        lowStock,
        products,
        customers,
        sales
      ];
}
