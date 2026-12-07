import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/features/pos/domain/entities/order_entity.dart';

/// بيرسم الإيصال كصورة بعرض ورق الطابعة الحرارية (576 نقطة = 80 مم).
/// بنستخدم محرك رسم فلاتر نفسه، فالعربي بيتوصل ويتشكّل صح بنفس الخط
/// المدمج في التطبيق، وبعدها الصورة بتتبعت للطابعة كـ raster.
class ReceiptRasterService {
  const ReceiptRasterService();

  static const String fontFamily = 'IBM Plex Sans Arabic';
  static const double paperWidth = 576;
  static const double _pad = 18;

  Future<ui.Image> render({
    required OrderEntity order,
    required String storeName,
  }) async {
    final blocks = _layout(order: order, storeName: storeName);
    final height = blocks.fold<double>(_pad, (sum, b) => sum + b.height) + _pad;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, paperWidth, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    var y = _pad;
    for (final block in blocks) {
      if (block.isDivider) {
        canvas.drawLine(
          Offset(_pad, y + 6),
          Offset(paperWidth - _pad, y + 6),
          Paint()
            ..color = const Color(0xFF000000)
            ..strokeWidth = 1.2,
        );
      } else {
        final painter = block.painter!;
        painter.paint(canvas, Offset(_pad, y));
      }
      y += block.height;
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      paperWidth.round(),
      height.ceil(),
    );
    picture.dispose();
    return image;
  }

  /// تحويل الصورة لـ PNG (للمعاينة قبل الطباعة أو للمشاركة).
  Future<Uint8List> toPng(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  List<_Block> _layout(
      {required OrderEntity order, required String storeName}) {
    final blocks = <_Block>[];
    void text(
      String value, {
      double size = 22,
      FontWeight weight = FontWeight.w400,
      TextAlign align = TextAlign.right,
      double gap = 6,
    }) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: size,
            fontWeight: weight,
            color: const Color(0xFF000000),
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: align,
      )..layout(maxWidth: paperWidth - _pad * 2);
      blocks.add(_Block.painter(painter, painter.height + gap));
    }

    text(storeName.isEmpty ? 'فاتورة بيع' : storeName,
        size: 30, weight: FontWeight.w700, align: TextAlign.center, gap: 4);
    text('فاتورة بيع', size: 20, align: TextAlign.center, gap: 12);
    text('رقم الفاتورة: ${order.invoiceNumber}');
    final date = order.createdAt;
    text('التاريخ: \u202A${date.year}/${_two(date.month)}/${_two(date.day)}'
        ' - ${_two(date.hour)}:${_two(date.minute)}\u202C');
    text('العميل: ${order.customerName ?? 'بيع نقدي'}', gap: 10);
    blocks.add(_Block.divider());

    for (final item in order.items) {
      text(item.product.name, size: 22, weight: FontWeight.w600, gap: 2);
      text(
        '${item.quantity} × ${item.product.sellPrice.toStringAsFixed(2)} = '
        '${item.subtotal.toStringAsFixed(2)} ج.م',
        size: 20,
        gap: 8,
      );
    }

    blocks.add(_Block.divider());
    text('الإجمالي: ${order.totalAmount.toStringAsFixed(2)} ج.م',
        size: 26, weight: FontWeight.w700, gap: 4);
    text('المدفوع: ${order.paidAmount.toStringAsFixed(2)} ج.م', size: 20);
    if (order.remainingAmount > 0) {
      text('المتبقي: ${order.remainingAmount.toStringAsFixed(2)} ج.م',
          size: 20, weight: FontWeight.w600, gap: 10);
    }
    text('شكرًا لتعاملكم معنا', size: 20, align: TextAlign.center, gap: 4);
    return blocks;
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}

class _Block {
  _Block.painter(this.painter, this.height) : isDivider = false;
  _Block.divider()
      : painter = null,
        isDivider = true,
        height = 16;

  final TextPainter? painter;
  final double height;
  final bool isDivider;
}
