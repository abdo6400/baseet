import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:baseet/core/theme/tokens/app_semantic_tokens.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';

/// فاتورة PDF بالعربي.
/// خط عربي واحد مدمج في التطبيق (IBM Plex Sans Arabic) بيتحمّل جوه الملف،
/// فمفيش اعتماد على خطوط الجهاز، والحروف بتوصل والتشكيل بيطلع صح.
/// الشكل: هيدر بلون العلامة بهدوء، جدول أعمدة واضح، إجمالي بارز، وفوتر بالبيانات.
class InvoicePdfService {
  static const String regularFontPath =
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf';
  static const String boldFontPath =
      'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf';

  const InvoicePdfService();

  Future<pw.Font> _font(String path) async =>
      pw.Font.ttf(await rootBundle.load(path));

  Future<Uint8List> build(InvoiceDocument doc) async {
    final regular = await _font(regularFontPath);
    final bold = await _font(boldFontPath);
    final brand = PdfColor.fromInt(AppLightSemanticTokens.primary.toARGB32());
    // الـ PDF مفيهاش شفافية، فبنعمل لون فاتح ثابت بمزج البراند مع الأبيض.
    final brandSoft = PdfColor.fromInt(
      _tint(AppLightSemanticTokens.primary.toARGB32(), 0.88),
    );
    final ink = PdfColor.fromInt(AppLightSemanticTokens.onSurface.toARGB32());
    final muted = PdfColor.fromInt(
      AppLightSemanticTokens.onSurfaceVariant.toARGB32(),
    );

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      title: 'فاتورة ${doc.invoiceNumber}',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        textDirection: pw.TextDirection.rtl,
        margin: const pw.EdgeInsets.all(20),
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Text(
                  'فاتورة ${doc.invoiceNumber} — تابع',
                  style: pw.TextStyle(fontSize: 9, color: muted),
                ),
              ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(color: PdfColors.grey400, height: 12),
            pw.Text(
              'شكرًا لتعاملكم معنا',
              style: pw.TextStyle(fontSize: 10, color: muted),
            ),
            if (doc.storePhone.isNotEmpty || doc.storeAddress.isNotEmpty)
              pw.Text(
                [
                  doc.storePhone,
                  doc.storeAddress,
                ].where((e) => e.isNotEmpty).join(' — '),
                style: pw.TextStyle(fontSize: 9, color: muted),
              ),
          ],
        ),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 12,
            ),
            decoration: pw.BoxDecoration(
              color: brandSoft,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              children: [
                pw.Text(
                  doc.storeName.isEmpty ? 'فاتورة بيع' : doc.storeName,
                  style: pw.TextStyle(
                    fontSize: doc.storeName.isEmpty ? 18 : 22,
                    fontWeight: pw.FontWeight.bold,
                    color: brand,
                  ),
                ),
                if (doc.storeName.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'فاتورة بيع',
                    style: pw.TextStyle(fontSize: 11, color: muted),
                  ),
                ],
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _meta('رقم الفاتورة', doc.invoiceNumber, ink, muted),
                    _meta('التاريخ', doc.dateText, ink, muted),
                    _meta('الوقت', doc.timeText, ink, muted),
                    _meta('الدفع', doc.paymentLabel, ink, muted),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  children: [
                    pw.Text(
                      'العميل: ',
                      style: pw.TextStyle(fontSize: 11, color: muted),
                    ),
                    pw.Text(
                      doc.customerName,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Table(
            // فواصل رأسية بين الأعمدة عشان حدود كل عمود تبان بوضوح.
            border: pw.TableBorder(
              verticalInside: pw.BorderSide(
                color: PdfColors.grey400,
                width: .5,
              ),
            ),
            // مكتبة الـ PDF بترص الأعمدة من الشمال لليمين دايمًا،
            // فبنبعتهم بالعكس عشان النتيجة النهائية تبقى RTL:
            // الإجمالي (شمال) ← السعر ← الكمية ← الصنف (يمين وأوسع عمود).
            columnWidths: {
              0: const pw.FixedColumnWidth(74),
              1: const pw.FixedColumnWidth(62),
              2: const pw.FixedColumnWidth(42),
              3: const pw.FlexColumnWidth(5),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: brandSoft),
                children: [
                  _cell('الإجمالي', bold: true, color: brand, center: true),
                  _cell('السعر', bold: true, color: brand, center: true),
                  _cell('الكمية', bold: true, color: brand, center: true),
                  _cell('الصنف', bold: true, color: brand),
                ],
              ),
              for (final line in doc.lines)
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(
                        color: PdfColors.grey300,
                        width: .5,
                      ),
                    ),
                  ),
                  children: [
                    _cell(
                      line.total.toStringAsFixed(2),
                      color: ink,
                      center: true,
                    ),
                    _cell(
                      line.price.toStringAsFixed(2),
                      color: ink,
                      center: true,
                    ),
                    _cell('${line.quantity}', color: ink, center: true),
                    _cell(line.name, color: ink),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400, width: .6),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              children: [
                if (doc.hasTax) ...[
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'الإجمالي قبل الضريبة',
                        style: pw.TextStyle(fontSize: 11, color: muted),
                      ),
                      pw.Text(
                        '${doc.subtotalBeforeTax.toStringAsFixed(2)} ج.م',
                        style: pw.TextStyle(fontSize: 11, color: ink),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        doc.taxLabel,
                        style: pw.TextStyle(fontSize: 11, color: muted),
                      ),
                      pw.Text(
                        '${doc.taxAmount.toStringAsFixed(2)} ج.م',
                        style: pw.TextStyle(fontSize: 11, color: ink),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 6),
                ],
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'الإجمالي',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: ink,
                      ),
                    ),
                    pw.Text(
                      '${doc.total.toStringAsFixed(2)} ج.م',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: brand,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'المدفوع',
                      style: pw.TextStyle(fontSize: 11, color: muted),
                    ),
                    pw.Text(
                      '${doc.paid.toStringAsFixed(2)} ج.م',
                      style: pw.TextStyle(fontSize: 11, color: ink),
                    ),
                  ],
                ),
                if (doc.isCredit) ...[
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'المتبقي (آجل)',
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: ink,
                        ),
                      ),
                      pw.Text(
                        '${doc.remaining.toStringAsFixed(2)} ج.م',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// مزج لون مع الأبيض بنسبة [amount] عشان نطلع خلفية فاتحة.
  static int _tint(int argb, double amount) {
    final a = (argb >> 24) & 0xFF;
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    int mix(int channel) =>
        (channel + (255 - channel) * amount).round().clamp(0, 255);
    return (a << 24) | (mix(r) << 16) | (mix(g) << 8) | mix(b);
  }

  pw.Widget _meta(String label, String value, PdfColor ink, PdfColor muted) =>
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 8, color: muted)),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: ink,
            ),
          ),
        ],
      );

  pw.Widget _cell(
    String text, {
    bool bold = false,
    required PdfColor color,
    bool center = false,
  }) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: pw.Text(
          text,
          textAlign: center ? pw.TextAlign.center : pw.TextAlign.right,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color,
          ),
        ),
      );
}
