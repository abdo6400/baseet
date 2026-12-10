import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// مكان حفظ المخرجات اللي بنفحصها بالعين. في الـ CI بيبقى مجلد مؤقت،
/// وبنقدر نوجّهه بـ BASEET_OUT_DIR (مثلًا /downloads) عشان نشوف الملفات.
Directory outputDir() {
  final fromEnv = Platform.environment['BASEET_OUT_DIR'];
  if (fromEnv != null && fromEnv.isNotEmpty) {
    return Directory(fromEnv)..createSync(recursive: true);
  }
  return Directory.systemTemp.createTempSync('baseet-print-');
}

/// تجربة سريعة: هل مكتبة pdf بتوصل حروف العربي صح مع خط مدمج؟
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('arabic pdf sample', () async {
    final out = outputDir();
    final regular = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Regular.ttf',
      ),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-Bold.ttf',
      ),
    );

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        textDirection: pw.TextDirection.rtl,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'بسيط - فاتورة بيع',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Text('التاريخ: 2026/12/07   رقم الفاتورة: INV-1003'),
            pw.Text('العميل: محمد أحمد'),
            pw.Divider(),
            pw.TableHelper.fromTextArray(
              headers: ['الصنف', 'الكمية', 'السعر', 'الإجمالي'],
              data: [
                ['شاي العروسة 250 جم', '2', '48.00', '96.00'],
                ['زيت عافية ذرة 800 مل', '1', '85.00', '85.00'],
                ['جبنة دومي بيضاء 500 جم', '3', '34.00', '102.00'],
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'الإجمالي: 283.00 ج.م',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Text('تشكيل: فَاتُورَةُ بَيْعٍ — شُكْرًا لِتَعَامُلِكُمْ'),
            pw.Text('أرقام مختلطة: 12 قلم + 3 كشاكيل = 15 صنف، الخصم 10%'),
          ],
        ),
      ),
    );

    final bytes = await doc.save();
    await File('${out.path}/arabic-test.pdf').writeAsBytes(bytes);
  });
}
