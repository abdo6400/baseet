import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/printing/services/esc_pos_raster.dart';
import 'package:baseet/features/printing/services/invoice_pdf_service.dart';
import 'package:baseet/features/printing/services/receipt_raster_service.dart';

/// بيتأكد إن كل المخرجات العربي (PDF + إيصال حراري) بتطلع صح:
/// حروف موصولة، اتجاه RTL، وأرقام في مكانها. الصور بتتحفظ في /downloads
/// عشان تتراجع بالعين.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('IBM Plex Sans Arabic')
      ..addFont(rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf'));
    await loader.load();
  });

  ProductEntity product(String name, double price) => ProductEntity(
        id: name,
        name: name,
        barcode: '000',
        categoryId: 'c1',
        categoryName: 'بقالة',
        buyPrice: price / 1.3,
        sellPrice: price,
        stockQuantity: 10,
      );

  final order = OrderEntity(
    id: 'o1',
    invoiceNumber: 'INV-1003',
    items: [
      CartItemEntity(product: product('شاي العروسة 250 جم', 48), quantity: 2),
      CartItemEntity(product: product('زيت عافية ذرة 800 مل', 85)),
      CartItemEntity(
          product: product('جبنة دومي بيضاء 500 جم', 34), quantity: 3),
    ],
    totalAmount: 283,
    paidAmount: 170,
    remainingAmount: 113,
    paymentMethod: PaymentMethod.debt,
    customerName: 'محمد أحمد',
    createdAt: DateTime(2026, 12, 7, 14, 35),
  );

  test('pdf و إيصال حراري بالعربي', () async {
    // ١) PDF بخط مدمج
    final pdf = await const InvoicePdfService()
        .build(order: order, storeName: 'بقالة النور');
    await File('/downloads/invoice-real.pdf').writeAsBytes(pdf);

    // ٢) الإيصال كصورة (نفس اللي هيتطبع على الحرارية)
    final image = await const ReceiptRasterService()
        .render(order: order, storeName: 'بقالة النور');
    final png = await const ReceiptRasterService().toPng(image);
    await File('/downloads/receipt-raster.png').writeAsBytes(png);

    // ٣) نفس الصورة كبيانات ESC/POS زي اللي بتوصل للطابعة
    final bytes = await const EscPosRaster().encode(image);
    await File('/downloads/receipt-escpos.bin').writeAsBytes(bytes);

    expect(pdf.length, greaterThan(1000));
    expect(bytes.length, greaterThan(1000));
    expect(image.width, ReceiptRasterService.paperWidth.round());
  });
}
