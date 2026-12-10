import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';
import 'package:baseet/features/printing/services/esc_pos_raster.dart';
import 'package:baseet/features/printing/services/invoice_pdf_service.dart';
import 'package:baseet/features/printing/services/receipt_raster_service.dart';

/// مكان حفظ المخرجات اللي بنفحصها بالعين. في الـ CI بيبقى مجلد مؤقت،
/// وبنقدر نوجّهه بـ BASEET_OUT_DIR (مثلًا /downloads) عشان نشوف الملفات.
Directory outputDir() {
  final fromEnv = Platform.environment['BASEET_OUT_DIR'];
  if (fromEnv != null && fromEnv.isNotEmpty) {
    return Directory(fromEnv)..createSync(recursive: true);
  }
  return Directory.systemTemp.createTempSync('baseet-print-');
}

/// بيتأكد إن كل المخرجات العربي (PDF + إيصال حراري) بتطلع صح:
/// حروف موصولة، اتجاه RTL، وأرقام في مكانها. الصور بتتحفظ في مجلد مؤقت (أو BASEET_OUT_DIR)
/// عشان تتراجع بالعين.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = outputDir();

  setUpAll(() async {
    final loader = FontLoader('IBM Plex Sans Arabic')
      ..addFont(
        rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
        ),
      )
      ..addFont(
        rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
        ),
      );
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
        product: product('جبنة دومي بيضاء 500 جم', 34),
        quantity: 3,
      ),
    ],
    totalAmount: 283,
    paidAmount: 170,
    remainingAmount: 113,
    paymentMethod: PaymentMethod.debt,
    customerName: 'محمد أحمد',
    createdAt: DateTime(2026, 12, 7, 14, 35),
  );

  // فاتورة عليها ضريبة 14%، عشان نتأكد إن سطور الضريبة بتطلع صح في الاتنين.
  final taxedOrder = OrderEntity(
    id: 'o2',
    invoiceNumber: 'INV-1004',
    items: [
      CartItemEntity(product: product('شاي العروسة 250 جم', 48), quantity: 2),
      CartItemEntity(product: product('زيت عافية ذرة 800 مل', 85)),
      CartItemEntity(
        product: product('جبنة دومي بيضاء 500 جم', 34),
        quantity: 3,
      ),
    ],
    totalAmount: 322.62,
    taxAmount: 39.62,
    taxRate: 14,
    paidAmount: 322.62,
    remainingAmount: 0,
    paymentMethod: PaymentMethod.cash,
    customerName: 'سارة علي',
    createdAt: DateTime(2026, 12, 7, 15, 10),
  );

  test('فاتورة عليها ضريبة: PDF وإيصال حراري', () async {
    final doc = InvoiceDocument.fromOrder(
      taxedOrder,
      storeName: 'بقالة النور',
      storePhone: '0100 123 4567',
      storeAddress: 'شارع الهرم، الجيزة',
    );
    expect(doc.hasTax, isTrue);
    expect(doc.subtotalBeforeTax, 283);

    final pdf = await const InvoicePdfService().build(doc);
    await File('${out.path}/invoice-tax.pdf').writeAsBytes(pdf);

    final pages = await const ReceiptRasterService().renderPages(doc);
    for (var i = 0; i < pages.length; i++) {
      final png = await const ReceiptRasterService().toPng(pages[i]);
      await File('${out.path}/receipt-tax-${i + 1}.png').writeAsBytes(png);
    }
  });

  test('pdf و إيصال حراري بالعربي', () async {
    final doc = InvoiceDocument.fromOrder(
      order,
      storeName: 'بقالة النور',
      storePhone: '0100 123 4567',
      storeAddress: 'شارع الهرم، الجيزة',
    );

    // ١) PDF بخط مدمج
    final pdf = await const InvoicePdfService().build(doc);
    await File('${out.path}/invoice-real.pdf').writeAsBytes(pdf);

    // ٢) الإيصال الحراري كصور (ورقة لكل مجموعة أصناف)
    final pages = await const ReceiptRasterService().renderPages(doc);
    for (var i = 0; i < pages.length; i++) {
      final png = await const ReceiptRasterService().toPng(pages[i]);
      await File('${out.path}/receipt-raster-${i + 1}.png').writeAsBytes(png);
    }

    // ٣) نفس أول ورقة كبيانات ESC/POS زي اللي بتوصل للطابعة
    final bytes = await const EscPosRaster().encode(pages.first);
    await File('${out.path}/receipt-escpos.bin').writeAsBytes(bytes);

    // ٤) فاتورة طويلة (20 صنف) للتأكد إن الترقيم بيكمل على أكتر من ورقة
    final longDoc = InvoiceDocument(
      storeName: doc.storeName,
      storePhone: doc.storePhone,
      storeAddress: doc.storeAddress,
      invoiceNumber: doc.invoiceNumber,
      createdAt: doc.createdAt,
      customerName: doc.customerName,
      paymentLabel: doc.paymentLabel,
      lines: [
        for (var i = 0; i < 20; i++)
          InvoiceLine(
            name: 'صنف تجريبي رقم ${i + 1} عشان نتأكد من الترقيم',
            quantity: i + 1,
            price: 12.5 + i,
            total: (12.5 + i) * (i + 1),
          ),
      ],
      total: 5000,
      paid: 3000,
      remaining: 2000,
    );
    final longPages = await const ReceiptRasterService().renderPages(longDoc);
    expect(longPages.length, greaterThan(1));
    for (var i = 0; i < longPages.length; i++) {
      final png = await const ReceiptRasterService().toPng(longPages[i]);
      await File('${out.path}/receipt-long-${i + 1}.png').writeAsBytes(png);
    }

    expect(pdf.length, greaterThan(1000));
    expect(bytes.length, greaterThan(1000));
    expect(pages.first.width, ReceiptRasterService.paperWidth.round());
  });
}
