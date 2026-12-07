import 'package:material_ui/material_ui.dart';

/// علامة المتجر: مربع أخضر بحرف أبيض.
///
/// نفس العلامة بتتستخدم في الشريط الجانبي وفي شاشة التفعيل، عشان البرنامج
/// يبقى له وش واحد مهما كان المكان.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(size * 10 / 44),
      ),
      child: Icon(
        Icons.storefront_outlined,
        size: size / 2,
        color: scheme.onPrimary,
      ),
    );
  }
}
