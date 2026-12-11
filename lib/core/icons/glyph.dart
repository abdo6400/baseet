import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// أيقونة واحدة في مجموعة بسيط.
///
/// كل الأيقونات على شبكة 24×24، بخط واحد سمكه 1.7، وأطرافه مدورة.
/// الرسم بيتوصف بمسار SVG عادي (M/L/H/V/C/Q/A/Z) عشان يفضل مقروء
/// وقابل للتعديل، وبيتحول لـ Path مرة واحدة وبيتخزن.
class AppGlyph {
  const AppGlyph(this.path, {this.fill = ''});

  /// المسار اللي بيتحدد بخط (stroke).
  final String path;

  /// مسار بيتلون بالكامل (نقط وأقراص صغيرة).
  final String fill;

  Path get strokedPath => _parse(path);

  Path get filledPath => fill.isEmpty ? Path() : _parse(fill);
}

/// نفس شكل الأيقونة على أي مقاس: بنحول من شبكة 24 لشبكة الشاشة.
const double _grid = 24;
const double _strokeWidth = 1.7;

class GlyphPainter extends CustomPainter {
  const GlyphPainter({
    required this.glyph,
    required this.color,
    this.weight = 1,
  });

  final AppGlyph glyph;
  final Color color;
  final double weight;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _grid;
    final matrix = Matrix4.diagonal3Values(scale, scale, 1).storage;

    final strokePath = glyph.strokedPath.transform(matrix);
    if (strokePath.getBounds().isEmpty == false) {
      canvas.drawPath(
        strokePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color
          ..strokeWidth = _strokeWidth * weight * scale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final fillPath = glyph.filledPath.transform(matrix);
    if (fillPath.getBounds().isEmpty == false) {
      canvas.drawPath(
        fillPath,
        Paint()
          ..style = PaintingStyle.fill
          ..color = color
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.weight != weight;
}

/// تحويل مسار SVG لمقاس Flutter. بيدعم الحروف المطلقة بس
/// (M L H V C Q A Z) وده اللي بنرسم بيه كل أيقوناتنا.
final Map<String, Path> _cache = <String, Path>{};

Path _parse(String data) {
  final cached = _cache[data];
  if (cached != null) return cached;

  final path = Path();
  final tokens = RegExp(r'[A-Za-z]|-?\d*\.?\d+(?:[eE][-+]?\d+)?')
      .allMatches(data)
      .map((m) => m.group(0)!)
      .toList();

  var i = 0;
  String command = 'M';
  double cx = 0;
  double cy = 0;
  double startX = 0;
  double startY = 0;

  bool isCommand(String token) => RegExp(r'[A-Za-z]').hasMatch(token);
  double next() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (isCommand(tokens[i])) {
      command = tokens[i++];
      if (command == 'Z' || command == 'z') {
        path.close();
        cx = startX;
        cy = startY;
        continue;
      }
    }

    switch (command) {
      case 'M':
        cx = next();
        cy = next();
        startX = cx;
        startY = cy;
        path.moveTo(cx, cy);
        command = 'L';
      case 'L':
        cx = next();
        cy = next();
        path.lineTo(cx, cy);
      case 'H':
        cx = next();
        path.lineTo(cx, cy);
      case 'V':
        cy = next();
        path.lineTo(cx, cy);
      case 'C':
        final x1 = next();
        final y1 = next();
        final x2 = next();
        final y2 = next();
        cx = next();
        cy = next();
        path.cubicTo(x1, y1, x2, y2, cx, cy);
      case 'Q':
        final x1 = next();
        final y1 = next();
        cx = next();
        cy = next();
        path.quadraticBezierTo(x1, y1, cx, cy);
      case 'A':
        final rx = next();
        final ry = next();
        final rotation = next();
        final largeArc = next() != 0;
        final clockwise = next() != 0;
        final x = next();
        final y = next();
        _arcTo(path, cx, cy, rx, ry, rotation, largeArc, clockwise, x, y);
        cx = x;
        cy = y;
      default:
        // حرف مش معروف: بنقف بدل ما نرسم غلط.
        i = tokens.length;
    }
  }

  _cache[data] = path;
  return path;
}

/// قوس SVG (نفس تحويل المواصفة) — بيتحول لسلسلة منحنيات تكعيبية.
void _arcTo(
  Path path,
  double x1,
  double y1,
  double rx,
  double ry,
  double rotationDeg,
  bool largeArc,
  bool clockwise,
  double x2,
  double y2,
) {
  if (rx == 0 || ry == 0) {
    path.lineTo(x2, y2);
    return;
  }
  final rotation = rotationDeg * math.pi / 180;
  final cos = math.cos(rotation);
  final sin = math.sin(rotation);

  final dx = (x1 - x2) / 2;
  final dy = (y1 - y2) / 2;
  final x1p = cos * dx + sin * dy;
  final y1p = -sin * dx + cos * dy;

  var rxs = rx.abs();
  var rys = ry.abs();
  final lambda = (x1p * x1p) / (rxs * rxs) + (y1p * y1p) / (rys * rys);
  if (lambda > 1) {
    final scale = math.sqrt(lambda);
    rxs *= scale;
    rys *= scale;
  }

  final sign = largeArc == clockwise ? -1.0 : 1.0;
  final numerator =
      rxs * rxs * rys * rys - rxs * rxs * y1p * y1p - rys * rys * x1p * x1p;
  final denominator =
      rxs * rxs * y1p * y1p + rys * rys * x1p * x1p;
  final factor = sign *
      math.sqrt(math.max(0, numerator / (denominator == 0 ? 1 : denominator)));
  final cxp = factor * rxs * y1p / rys;
  final cyp = -factor * rys * x1p / rxs;

  final centerX = cos * cxp - sin * cyp + (x1 + x2) / 2;
  final centerY = sin * cxp + cos * cyp + (y1 + y2) / 2;

  double angle(double ux, double uy, double vx, double vy) {
    final dot = ux * vx + uy * vy;
    final len = math.sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy));
    if (len == 0) return 0;
    var value = dot / len;
    value = value.clamp(-1.0, 1.0);
    final a = math.acos(value);
    return (ux * vy - uy * vx) < 0 ? -a : a;
  }

  final startAngle =
      angle(1, 0, (x1p - cxp) / rxs, (y1p - cyp) / rys);
  var sweepAngle = angle(
    (x1p - cxp) / rxs,
    (y1p - cyp) / rys,
    (-x1p - cxp) / rxs,
    (-y1p - cyp) / rys,
  );
  if (!clockwise && sweepAngle > 0) {
    sweepAngle -= 2 * math.pi;
  } else if (clockwise && sweepAngle < 0) {
    sweepAngle += 2 * math.pi;
  }

  final segments = (sweepAngle.abs() / (math.pi / 2)).ceil().clamp(1, 4);
  final delta = sweepAngle / segments;
  final t = 4 / 3 * math.tan(delta / 4);

  var currentAngle = startAngle;
  var currentX = x1;
  var currentY = y1;

  for (var s = 0; s < segments; s++) {
    final nextAngle = currentAngle + delta;
    final cosA = math.cos(currentAngle);
    final sinA = math.sin(currentAngle);
    final cosB = math.cos(nextAngle);
    final sinB = math.sin(nextAngle);

    final endX = centerX + cos * rxs * cosB - sin * rys * sinB;
    final endY = centerY + sin * rxs * cosB + cos * rys * sinB;

    final control1X =
        currentX + t * (-cos * rxs * sinA - sin * rys * cosA);
    final control1Y =
        currentY + t * (-sin * rxs * sinA + cos * rys * cosA);
    final control2X = endX - t * (-cos * rxs * sinB - sin * rys * cosB);
    final control2Y = endY - t * (-sin * rxs * sinB + cos * rys * cosB);

    path.cubicTo(control1X, control1Y, control2X, control2Y, endX, endY);
    currentAngle = nextAngle;
    currentX = endX;
    currentY = endY;
  }
}
