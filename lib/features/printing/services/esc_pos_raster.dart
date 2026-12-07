import 'dart:typed_data';
import 'dart:ui' as ui;

/// تحويل صورة الإيصال لبيانات ESC/POS كصورة نقطية (raster).
/// الطابعات الحرارية الرخيصة مش بتطبع عربي في وضع النص، فبنبعت
/// الإيصال كصورة مرسومة بخط عربي مدمج — النتيجة مضمونة على أي طابعة ESC/POS.
class EscPosRaster {
  const EscPosRaster();

  /// عرض ورق 80 مم على 203 dpi ≈ 576 نقطة.
  static const int paperWidthDots = 576;

  Future<Uint8List> encode(ui.Image image, {bool cut = true}) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) {
      throw StateError('تعذر قراءة صورة الإيصال');
    }
    final pixels = data.buffer.asUint8List();
    final width = image.width;
    final height = image.height;
    final bytesPerRow = (width + 7) ~/ 8;
    final out = BytesBuilder();

    // تهيئة الطابعة.
    out.add(<int>[0x1B, 0x40]);
    // GS v 0: طباعة صورة نقطية.
    out.add(<int>[
      0x1D,
      0x76,
      0x30,
      0x00,
      bytesPerRow % 256,
      bytesPerRow ~/ 256,
      height % 256,
      height ~/ 256,
    ]);

    for (var y = 0; y < height; y++) {
      final row = Uint8List(bytesPerRow);
      for (var x = 0; x < width; x++) {
        final index = (y * width + x) * 4;
        final r = pixels[index];
        final g = pixels[index + 1];
        final b = pixels[index + 2];
        final a = pixels[index + 3];
        // أي بكسل غامق = نقطة سوداء (1).
        final luminance = (0.299 * r + 0.587 * g + 0.114 * b) * (a / 255);
        if (luminance < 160) {
          row[x >> 3] |= 0x80 >> (x & 7);
        }
      }
      out.add(row);
    }

    out.add(<int>[0x1B, 0x64, 0x04]); // تغذية 4 سطور
    if (cut) {
      out.add(<int>[0x1D, 0x56, 0x42, 0x00]); // قص جزئي
    }
    return out.toBytes();
  }
}
