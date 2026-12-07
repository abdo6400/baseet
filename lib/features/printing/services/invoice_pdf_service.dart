import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:baseet/features/pos/domain/entities/order_entity.dart';

/// فاتورة PDF بالعربي.
/// خط عربي واحد مدمج في التطبيق (IBM Plex Sans Arabic) بيتحمّل جوه الملف،
/// فمفيش اعتماد على خطوط الجهاز، والحروف بتوصل والتشكيل بيطلع صح.
class InvoicePdfService {
  static const String regularFontPath =
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf';
  static const String boldFontPath =
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf';

  const InvoicePdfService();

  Future<pw.Font> _font(String path) async =>
      pw.Font.ttf(await rootBundle.load(path));

  Future<Uint8List> build({
    required OrderEntity order,
    required String storeName,
  }) async {
    final regular = await _font(regularFontPath);
    final bold = await _font(boldFontPath);
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      title: 'فاتورة ${order.invoiceNumber}',
    );

    final date = order.createdAt;
    // التاريخ والوقت بيتكتبوا كـ Text منفصلين، لأن أي كتلة أرقام جوه
    // نص عربي واحد ممكن الترتيب بتاعها يتقلب.
    final dateText = '${date.year}/${_two(date.month)}/${_two(date.day)}';
    final timeText = '${_two(date.hour)}:${_two(date.minute)}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        textDirection: pw.TextDirection.rtl,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              storeName.isEmpty ? 'فاتورة بيع' : storeName,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text('فاتورة بيع',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 12)),
            pw.SizedBox(height: 10),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('رقم الفاتورة: ${order.invoiceNumber}'),
                pw.Row(
                  children: [
                    pw.Text('التاريخ: '),
                    pw.Text(dateText),
                    pw.Text(' - '),
                    pw.Text(timeText),
                  ],
                ),
              ],
            ),
            pw.Text('العميل: ${order.customerName ?? 'بيع نقدي'}'),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const ['الصنف', 'الكمية', 'السعر', 'الإجمالي'],
              headerStyle:
                  pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 11),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey300),
              cellAlignments: {
                0: pw.Alignment.centerRight,
                1: pw.Alignment.center,
                2: pw.Alignment.center,
                3: pw.Alignment.centerLeft,
              },
              data: [
                for (final item in order.items)
                  [
                    item.product.name,
                    '${item.quantity}',
                    item.product.sellPrice.toStringAsFixed(2),
                    item.subtotal.toStringAsFixed(2),
                  ],
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('الإجمالي',
                    style: pw.TextStyle(
                        fontSize: 13, fontWeight: pw.FontWeight.bold)),
                pw.Text('${order.totalAmount.toStringAsFixed(2)} ج.م',
                    style: pw.TextStyle(
                        fontSize: 13, fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.SizedBox(height: 2),
            pw.Text('المدفوع: ${order.paidAmount.toStringAsFixed(2)} ج.م'),
            if (order.remainingAmount > 0)
              pw.Text(
                  'المتبقي: ${order.remainingAmount.toStringAsFixed(2)} ج.م'),
            pw.Spacer(),
            pw.Divider(),
            pw.Text('شكرًا لتعاملكم معنا',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
