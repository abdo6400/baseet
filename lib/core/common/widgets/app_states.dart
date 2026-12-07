import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/app_icons.dart';

/// حالة فاضية مصممة: أيقونة في دايرة، عنوان، سطر توضيحي، وزرار اختياري.
/// بدل سطر نص رمادي في نص الشاشة.
class AppEmptyState extends StatelessWidget {
  final dynamic icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.12,
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppIcon(
                  icon,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.s1),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.s4),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// حالة خطأ مصممة: نفس شكل الفاضي بس بلون التنبيه وزرار «حاول تاني».
class AppErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const AppErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.warning,
                  size: 24,
                  color: theme.colorScheme.error,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.s3),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('حاول تاني'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// هيكل تحميل بيلف مكان المحتوى بدل ما الشاشة تفضل فاضية.
class AppLoadingState extends StatelessWidget {
  final int rows;
  const AppLoadingState({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      itemCount: rows,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s2),
      itemBuilder: (context, index) => Container(
        height: 52,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}
