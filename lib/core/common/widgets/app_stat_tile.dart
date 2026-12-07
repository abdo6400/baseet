import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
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

  const AppStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = AppStatTone.money,
    this.hint,
  });

  Color _valueColor(ColorScheme scheme) {
    switch (tone) {
      case AppStatTone.debt:
        return scheme.secondary;
      case AppStatTone.warning:
        return scheme.tertiary;
      case AppStatTone.money:
        return scheme.primary;
      case AppStatTone.normal:
        return scheme.onSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.s1),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              color: _valueColor(theme.colorScheme),
              fontWeight: FontWeight.w700,
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
