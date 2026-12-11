import 'dart:ui' show FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';
import 'package:baseet/core/theme/tokens/app_semantic_colors.dart';
import 'package:baseet/core/utils/money.dart';

/// لوحة بيضاء بسطر شعري — الحاجة اللي كل شاشة مبنية منها.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s5),
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// عنوان قسم جوه صفحة، ومعه إجراء على الشمال لو محتاج.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// رقم فلوس: بخط العرض، بأرقام ثابتة العرض، والعملة صغيرة جانبه.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.value, {
    super.key,
    this.size = AppTypographyTokens.moneyLg,
    this.color,
    this.currencyColor,
    this.weight = FontWeight.w700,
    this.showCurrency = true,
    this.align = TextAlign.start,
  });

  final num value;
  final double size;
  final Color? color;
  final Color? currencyColor;
  final FontWeight weight;
  final bool showCurrency;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = color ?? scheme.onSurface;

    // الرقم بيصغر لو المكان ضيق بدل ما يتقطع بـ«...».
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: align == TextAlign.end
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '\u2066${arabicAmount(value)}\u2069',
              style: TextStyle(
                fontFamily: AppTypographyTokens.displayFontFamily,
                fontSize: size,
                height: 1.15,
                fontWeight: weight,
                color: ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (showCurrency)
              TextSpan(
                text: '  ${'pos_currency'.lang}',
                style: TextStyle(
                  fontFamily:
                      Theme.of(context).textTheme.bodyMedium?.fontFamily,
                  fontSize: size * 0.46,
                  fontWeight: FontWeight.w500,
                  color: currencyColor ?? ink.withValues(alpha: 0.55),
                ),
              ),
          ],
        ),
        textAlign: align,
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

enum StatTone { normal, accent, success, warning, danger }

/// رقم واحد في لوحة: عنوان صغير، رقم كبير، وسطر تحته.
class StatBlock extends StatelessWidget {
  const StatBlock({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.icon,
    this.tone = StatTone.normal,
    this.compact = false,
    this.onTap,
  });

  final String label;
  final Widget value;
  final String? hint;
  final dynamic icon;
  final StatTone tone;
  final bool compact;
  final VoidCallback? onTap;

  Color _toneColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppSemanticColors.of(context);
    switch (tone) {
      case StatTone.accent:
        return colors.accent;
      case StatTone.success:
        return colors.success;
      case StatTone.warning:
        return colors.warning;
      case StatTone.danger:
        return colors.debt;
      case StatTone.normal:
        return scheme.onSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final toneColor = _toneColor(context);

    return AppCard(
      padding: EdgeInsets.all(compact ? AppSpacing.s4 : AppSpacing.s5),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: toneColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: AppIcon(icon, size: 15, color: toneColor),
                ),
                const SizedBox(width: AppSpacing.s2),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          DefaultTextStyle.merge(
            style: TextStyle(color: toneColor),
            child: value,
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum ChipTone { neutral, success, warning, danger, accent }

/// وسم صغير: حالة فاتورة، نوع عميل، تنبيه.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = ChipTone.neutral,
    this.icon,
  });

  final String label;
  final ChipTone tone;
  final dynamic icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppSemanticColors.of(context);
    final color = switch (tone) {
      ChipTone.success => colors.success,
      ChipTone.warning => colors.warning,
      ChipTone.danger => colors.debt,
      ChipTone.accent => colors.accent,
      ChipTone.neutral => scheme.onSurfaceVariant,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

/// سطر فاصل رفيع جوه لوحة.
class HairLine extends StatelessWidget {
  const HairLine({super.key, this.vertical = false});

  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outlineVariant;
    return vertical
        ? Container(width: 1, height: double.infinity, color: color)
        : Container(height: 1, width: double.infinity, color: color);
  }
}
