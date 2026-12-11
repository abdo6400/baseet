import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:baseet/core/icons/glyph.dart';

/// أيقونة التطبيق: بترسم من مجموعة بسيط ([AppGlyph])، وبتقبل كمان
/// أيقونات Material القديمة عشان أي مكان لسه مااتنقلش يفضل شغال.
class AppIcon extends StatelessWidget {
  final dynamic icon;
  final double? size;
  final Color? color;

  /// تخانة الخط بالنسبة للأصل (1 = 1.7 على شبكة 24).
  final double weight;

  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.weight = 1,
  });

  @override
  Widget build(BuildContext context) {
    final defaultColor =
        IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    final defaultSize = IconTheme.of(context).size ?? 24.0;
    final resolvedSize = size ?? defaultSize;
    final resolvedColor = color ?? defaultColor;

    if (icon is AppGlyph) {
      return SizedBox(
        width: resolvedSize,
        height: resolvedSize,
        child: CustomPaint(
          painter: GlyphPainter(
            glyph: icon as AppGlyph,
            color: resolvedColor,
            weight: weight,
          ),
        ),
      );
    }

    if (icon is IconData) {
      return Icon(
        icon as IconData,
        size: resolvedSize,
        color: resolvedColor,
      );
    }

    return HugeIcon(
      icon: icon,
      color: resolvedColor,
      size: resolvedSize,
    );
  }
}
