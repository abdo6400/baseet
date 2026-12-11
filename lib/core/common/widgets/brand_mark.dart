import 'package:material_ui/material_ui.dart';

/// علامة بسيط: مربع الحبر، وجواه "ب" مرسومة بخط واحد — عداد المتجر
/// ونقطة تحته. نفس الرسم في أي مكان: الشريط الجانبي، شاشة التفعيل،
/// وأيقونة التطبيق.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.showTile = true});

  final double size;
  final bool showTile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mark = CustomPaint(
      painter: BrandGlyphPainter(
        ink: showTile ? scheme.onPrimary : scheme.primary,
        dot: scheme.tertiary,
      ),
    );

    if (!showTile) {
      return SizedBox(width: size, height: size, child: mark);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      padding: EdgeInsets.all(size * 0.17),
      child: mark,
    );
  }
}

/// رسم العلامة على شبكة 24×24 عشان تتقري على أي مقاس.
class BrandGlyphPainter extends CustomPainter {
  const BrandGlyphPainter({required this.ink, required this.dot});

  final Color ink;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    final matrix = Matrix4.diagonal3Values(scale, scale, 1).storage;

    // العدّاد: خط أفقي بيرتفع في آخره — ده جسم الباء.
    final bar = (Path()
          ..moveTo(5.2, 12.4)
          ..lineTo(16.0, 12.4)
          ..lineTo(16.0, 9.0))
        .transform(matrix);
    canvas.drawPath(
      bar,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = ink
        ..strokeWidth = 4.6 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // النقطة: مربع صغير مدور، بلون الفلوس.
    final dotRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(10.2 * scale, 16.2 * scale, 4.4 * scale, 4.4 * scale),
      Radius.circular(1.4 * scale),
    );
    canvas.drawRRect(dotRect, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(covariant BrandGlyphPainter old) =>
      old.ink != ink || old.dot != dot;
}

/// اسم البرنامج جانب العلامة (للشريط الجانبي والشاشات الكبيرة).
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.size = 38,
    this.subtitle,
    this.onDark = false,
  });

  final double size;
  final String? subtitle;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink =
        onDark ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: size),
        const SizedBox(width: 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'بسيط',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitle!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: ink.withValues(alpha: 0.6),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
