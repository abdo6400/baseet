import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';

/// بيرسم الإيصال الحراري كصورة بعرض ورق 80 مم (576 نقطة).
/// محرك رسم فلاتر هو اللي بيرسم، فالعربي بيتوصل ويتشكّل صح بنفس الخط
/// المدمج في التطبيق. الشكل أبيض وأسود: الترتيب بالمسافات والأوزان
/// والخطوط الفاصلة، والأرقام في أعمدة مضبوطة على سطور واحدة.
class ReceiptRasterService {
  const ReceiptRasterService();

  static const String fontFamily = 'IBM Plex Sans Arabic';
  static const double paperWidth = 576;
  static const double _pad = 18;
  static const int _linesPerPage = 12;

  // أعمدة الجدول: الاسم بياخد الباقي، والأرقام أعمدة ثابتة.
  static const double _qtyW = 54;
  static const double _priceW = 92;
  static const double _totalW = 108;
  static const double _contentW = paperWidth - _pad * 2;
  static const double _nameW = _contentW - _qtyW - _priceW - _totalW;

  Future<List<ui.Image>> renderPages(InvoiceDocument doc) async {
    final chunks = <List<InvoiceLine>>[];
    if (doc.lines.isEmpty) {
      chunks.add(const []);
    } else {
      for (var i = 0; i < doc.lines.length; i += _linesPerPage) {
        chunks.add(
          doc.lines.sublist(i, math.min(i + _linesPerPage, doc.lines.length)),
        );
      }
    }

    final images = <ui.Image>[];
    for (var i = 0; i < chunks.length; i++) {
      images.add(
        await _renderPage(
          doc,
          chunks[i],
          pageIndex: i,
          pageCount: chunks.length,
        ),
      );
    }
    return images;
  }

  Future<ui.Image> renderFirstPage(InvoiceDocument doc) async =>
      (await renderPages(doc)).first;

  Future<Uint8List> toPng(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<ui.Image> _renderPage(
    InvoiceDocument doc,
    List<InvoiceLine> lines, {
    required int pageIndex,
    required int pageCount,
  }) async {
    final ops = _layout(doc, lines, pageIndex: pageIndex, pageCount: pageCount);
    final height = ops.fold<double>(_pad, (sum, op) => sum + op.height) + _pad;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, paperWidth, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    var y = _pad;
    for (final op in ops) {
      op.paint(canvas, y);
      y += op.height;
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(paperWidth.round(), height.ceil());
    picture.dispose();
    return image;
  }

  List<_Op> _layout(
    InvoiceDocument doc,
    List<InvoiceLine> lines, {
    required int pageIndex,
    required int pageCount,
  }) {
    final ops = <_Op>[];
    const right = paperWidth - _pad;
    const qtyCenter = right - _nameW - _qtyW / 2;
    const priceCenter = right - _nameW - _qtyW - _priceW / 2;
    const totalCenter = right - _nameW - _qtyW - _priceW - _totalW / 2;

    _Cell cell(
      String value, {
      required double x,
      required double width,
      double size = 19,
      FontWeight weight = FontWeight.w400,
      TextAlign align = TextAlign.right,
    }) =>
        _Cell(value, x, width, size, weight, align);

    // سطر واحد فيه كذا خلية جنب بعض.
    void row(
      List<_Cell> cells, {
      double gap = 8,
      double? ruleAfter,
      bool columns = false,
    }) {
      final painters = <_Painted>[];
      var h = 0.0;
      for (final c in cells) {
        final painter = TextPainter(
          text: TextSpan(
            text: c.text,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: c.size,
              fontWeight: c.weight,
              color: const Color(0xFF000000),
            ),
          ),
          textDirection: TextDirection.rtl,
          textAlign: c.align,
        )..layout(maxWidth: c.width);
        // بنحسب مكان الرسم من عرض النص نفسه، مش من محاذاة الـ TextPainter،
        // عشان كل سطر يفضل مربوط بحافة الورقة اليمين مهما كان طول النص.
        final dx = switch (c.align) {
          TextAlign.right => c.x + c.width - painter.width,
          TextAlign.center => c.x + (c.width - painter.width) / 2,
          _ => c.x,
        };
        painters.add(_Painted(painter, dx));
        h = math.max(h, painter.height);
      }
      ops.add(
        _Op.row(
          painters,
          h + gap,
          ruleAfter,
          columns
              ? const [
                  right - _nameW,
                  right - _nameW - _qtyW,
                  right - _nameW - _qtyW - _priceW,
                ]
              : const [],
        ),
      );
    }

    // سطر نص واحد بعرض الورقة (عناوين، إجماليات).
    void full(
      String value, {
      double size = 20,
      FontWeight weight = FontWeight.w400,
      TextAlign align = TextAlign.right,
      double gap = 6,
      double? ruleAfter,
    }) =>
        row(
          [
            cell(
              value,
              x: _pad,
              width: _contentW,
              size: size,
              weight: weight,
              align: align,
            ),
          ],
          gap: gap,
          ruleAfter: ruleAfter,
        );

    void rule({double weight = 1, double gap = 10}) =>
        ops.add(_Op.rule(weight, gap));

    // الهيدر: اسم المحل كبير في النص.
    if (pageIndex == 0) {
      if (doc.storeName.isEmpty) {
        // مفيش اسم محل متسجل: نكتب نوع المستند لوحده بدل ما يتكرر مرتين.
        full(
          'فاتورة بيع',
          size: 30,
          weight: FontWeight.w700,
          align: TextAlign.center,
          gap: 10,
        );
      } else {
        full(
          doc.storeName,
          size: 32,
          weight: FontWeight.w700,
          align: TextAlign.center,
          gap: 4,
        );
        full('فاتورة بيع', size: 20, align: TextAlign.center, gap: 10);
      }
    } else {
      full(
        'فاتورة ${doc.invoiceNumber} — تابع',
        size: 22,
        weight: FontWeight.w700,
        align: TextAlign.center,
        gap: 4,
      );
      full(
        'صفحة ${pageIndex + 1} من $pageCount',
        size: 16,
        align: TextAlign.center,
        gap: 10,
      );
    }
    rule(weight: 2, gap: 12);

    // بلوك البيانات: رقم الفاتورة يمين، والتاريخ شمال، على سطر واحد.
    row([
      cell(
        'رقم الفاتورة: ${doc.invoiceNumber}',
        x: right - _nameW - _qtyW,
        width: _nameW + _qtyW,
      ),
      cell(
        '${doc.dateText} - ${doc.timeText}',
        x: _pad,
        width: _priceW + _totalW,
        align: TextAlign.left,
      ),
    ], gap: 4);
    row([
      cell('العميل: ${doc.customerName}', x: right - _nameW, width: _nameW),
      cell(
        'الدفع: ${doc.paymentLabel}',
        x: _pad,
        width: _priceW + _totalW + _qtyW,
        align: TextAlign.left,
      ),
    ], gap: 10);
    rule(gap: 12);

    // عناوين الأعمدة.
    row(
      [
        cell(
          'الصنف',
          x: right - _nameW,
          width: _nameW,
          size: 18,
          weight: FontWeight.w700,
        ),
        cell(
          'الكمية',
          x: qtyCenter - _qtyW / 2,
          width: _qtyW,
          size: 18,
          weight: FontWeight.w700,
          align: TextAlign.center,
        ),
        cell(
          'السعر',
          x: priceCenter - _priceW / 2,
          width: _priceW,
          size: 18,
          weight: FontWeight.w700,
          align: TextAlign.center,
        ),
        cell(
          'الإجمالي',
          x: totalCenter - _totalW / 2,
          width: _totalW,
          size: 18,
          weight: FontWeight.w700,
          align: TextAlign.center,
        ),
      ],
      gap: 8,
      ruleAfter: 1,
      columns: true,
    );

    // الأصناف: كل صنف سطر واحد بأربع خلايا.
    for (final line in lines) {
      row(
        [
          cell(line.name, x: right - _nameW, width: _nameW),
          cell(
            '${line.quantity}',
            x: qtyCenter - _qtyW / 2,
            width: _qtyW,
            align: TextAlign.center,
          ),
          cell(
            line.price.toStringAsFixed(2),
            x: priceCenter - _priceW / 2,
            width: _priceW,
            align: TextAlign.center,
          ),
          cell(
            line.total.toStringAsFixed(2),
            x: totalCenter - _totalW / 2,
            width: _totalW,
            align: TextAlign.center,
          ),
        ],
        gap: 6,
        ruleAfter: 0.5,
        columns: true,
      );
    }

    // الإجمالي بارز، وتحته المدفوع والمتبقي.
    rule(weight: 2, gap: 10);
    if (doc.hasTax) {
      row([
        cell(
          'الإجمالي قبل الضريبة',
          x: right - _nameW,
          width: _nameW,
          size: 18,
        ),
        cell(
          '${doc.subtotalBeforeTax.toStringAsFixed(2)} ج.م',
          x: _pad,
          width: _priceW + _totalW + _qtyW,
          size: 18,
          align: TextAlign.left,
        ),
      ], gap: 4);
      row([
        cell(doc.taxLabel, x: right - _nameW, width: _nameW, size: 18),
        cell(
          '${doc.taxAmount.toStringAsFixed(2)} ج.م',
          x: _pad,
          width: _priceW + _totalW + _qtyW,
          size: 18,
          align: TextAlign.left,
        ),
      ], gap: 4);
      rule(gap: 6);
    }
    row([
      cell(
        'الإجمالي',
        x: right - _nameW,
        width: _nameW,
        size: 24,
        weight: FontWeight.w700,
      ),
      cell(
        '${doc.total.toStringAsFixed(2)} ج.م',
        x: _pad,
        width: _priceW + _totalW + _qtyW,
        size: 26,
        weight: FontWeight.w700,
        align: TextAlign.left,
      ),
    ], gap: 6);
    row([
      cell('المدفوع', x: right - _nameW, width: _nameW, size: 18),
      cell(
        '${doc.paid.toStringAsFixed(2)} ج.م',
        x: _pad,
        width: _priceW + _totalW + _qtyW,
        size: 18,
        align: TextAlign.left,
      ),
    ], gap: 4);
    if (doc.isCredit) {
      row([
        cell(
          'المتبقي (آجل)',
          x: right - _nameW,
          width: _nameW,
          size: 20,
          weight: FontWeight.w700,
        ),
        cell(
          '${doc.remaining.toStringAsFixed(2)} ج.م',
          x: _pad,
          width: _priceW + _totalW + _qtyW,
          size: 20,
          weight: FontWeight.w700,
          align: TextAlign.left,
        ),
      ], gap: 8);
    }

    rule(gap: 12);
    full('شكرًا لتعاملكم معنا', size: 18, align: TextAlign.center, gap: 4);
    final contact = [
      doc.storePhone,
      doc.storeAddress,
    ].where((e) => e.isNotEmpty).join(' — ');
    if (contact.isNotEmpty) {
      full(contact, size: 16, align: TextAlign.center, gap: 2);
    }
    if (pageCount > 1) {
      full(
        'صفحة ${pageIndex + 1} من $pageCount',
        size: 14,
        align: TextAlign.center,
        gap: 2,
      );
    }
    return ops;
  }
}

class _Cell {
  const _Cell(
    this.text,
    this.x,
    this.width,
    this.size,
    this.weight,
    this.align,
  );
  final String text;
  final double x;
  final double width;
  final double size;
  final FontWeight weight;
  final TextAlign align;
}

class _Painted {
  const _Painted(this.painter, this.x);
  final TextPainter painter;
  final double x;
}

class _Op {
  _Op.row(this.cells, this.height, this.ruleAfter, this.columns)
      : thickness = 0;
  _Op.rule(this.thickness, this.height)
      : cells = const [],
        ruleAfter = null,
        columns = const [];

  final List<_Painted> cells;
  final double height;
  final double thickness;
  final double? ruleAfter;
  final List<double> columns;

  void paint(Canvas canvas, double y) {
    for (final c in cells) {
      c.painter.paint(canvas, Offset(c.x, y));
    }
    for (final x in columns) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + height),
        Paint()
          ..color = const Color(0xFF9E9E9E)
          ..strokeWidth = 0.6,
      );
    }
    final rule = ruleAfter;
    if (rule != null) {
      canvas.drawLine(
        Offset(ReceiptRasterService._pad, y + height - 4),
        Offset(
          ReceiptRasterService.paperWidth - ReceiptRasterService._pad,
          y + height - 4,
        ),
        Paint()
          ..color = const Color(0xFF000000)
          ..strokeWidth = rule,
      );
    }
    if (thickness > 0) {
      canvas.drawLine(
        Offset(ReceiptRasterService._pad, y + height / 2),
        Offset(
          ReceiptRasterService.paperWidth - ReceiptRasterService._pad,
          y + height / 2,
        ),
        Paint()
          ..color = const Color(0xFF000000)
          ..strokeWidth = thickness,
      );
    }
  }
}
