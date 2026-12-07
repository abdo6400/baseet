import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

enum AppStatTone { normal, money, debt, warning }

/// رقم واحد مهم في كارت صغير: عنوان + قيمة + أيقونة.
/// مستخدم في الرئيسية والديون والتقارير عشان الأرقام تبان بنفس الشكل.
class AppStatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final AppStatTone tone;
  final String? hint;

  /// true: الرقم بحجم أصغر. للعدادات (عدد المنتجات مثلًا) عشان الفلوس
  /// تفضل هي أكبر حاجة في الشاشة.
  final bool compactValue;

  const AppStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = AppStatTone.money,
    this.hint,
    this.compactValue = false,
  });

  // اللون دور مش ذوق: الأحمر للفلوس اللي علينا، والبرتقالي للتحذير،
  // والباقي نص عادي. الأخضر محجوز للأكشن الأساسي والهوية.
  Color _valueColor(ColorScheme scheme) {
    switch (tone) {
      case AppStatTone.debt:
        return scheme.error;
      case AppStatTone.warning:
        return scheme.tertiary;
      case AppStatTone.money:
      case AppStatTone.normal:
        return scheme.onSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        // من غير ظل: حدود رفيعة على خلفية فاتحة هي اللغة.
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // التسمية صغيرة وهادية فوق، والرقم هو أكبر حاجة في الكارت.
          Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // التفصيل الصغير جنب التسمية، مش سطر لوحده تحت الرقم،
              // عشان التسمية والرقم يبقوا مجموعة واحدة.
              if (hint != null) ...[
                const SizedBox(width: AppSpacing.s1),
                Text(
                  hint!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const Spacer(),
              Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: AppSpacing.s1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (compactValue
                    ? theme.textTheme.headlineLarge
                    : theme.textTheme.displaySmall)
                ?.copyWith(
              height: 1.2,
              color: _valueColor(theme.colorScheme),
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
