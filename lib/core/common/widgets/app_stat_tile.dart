import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

enum AppStatTone { normal, money, debt, warning }

/// رقم واحد مهم في كارت صغير: تسمية + رقم + سطر صغير تحت الرقم.
/// مستخدم في الرئيسية والديون والتقارير عشان الأرقام تبان بنفس الشكل.
class AppStatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final AppStatTone tone;
  final String? hint;

  /// سطر صغير تحت الرقم (زي «٢٣ عميل عليهم ديون»).
  final String? secondary;

  /// السطر الصغير بلون تحذير (أحمر) بدل الرمادي.
  final bool secondaryIsAlarm;

  /// كارت إنذار: حد برتقالي على الطرف وأيقونة تحذير.
  final bool alarm;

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
    this.secondary,
    this.secondaryIsAlarm = false,
    this.alarm = false,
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
    final scheme = theme.colorScheme;
    final accent = alarm ? scheme.tertiary : scheme.outlineVariant;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: scheme.surface,
        // من غير ظل: حدود رفيعة على خلفية فاتحة هي اللغة.
        borderRadius: BorderRadius.circular(10),
        border: Border(
          top: BorderSide(color: accent),
          right: BorderSide(color: accent),
          bottom: BorderSide(color: accent),
          // كارت الإنذار: حد برتقالي أعرض على الطرف.
          left: BorderSide(
            color: alarm ? scheme.tertiary : scheme.outlineVariant,
            width: alarm ? 3 : 1,
          ),
        ),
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
                  maxLines: 2,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s1),
              const Spacer(),
              Icon(
                icon,
                size: 16,
                color: alarm ? scheme.tertiary : scheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                (compactValue
                        ? theme.textTheme.headlineLarge
                        : theme.textTheme.displaySmall)
                    ?.copyWith(
                      height: 1.2,
                      color: _valueColor(scheme),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      fontFeatures: [ui.FontFeature.tabularFigures()],
                    ),
          ),
          if (secondary != null) ...[
            const SizedBox(height: 2),
            Text(
              secondary!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: secondaryIsAlarm
                    ? scheme.error
                    : scheme.onSurfaceVariant,
                fontWeight: secondaryIsAlarm
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
