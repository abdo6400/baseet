import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

/// إطار الصفحة: عنوان وسطر توضيحي وإجراءات على الديسكتوب،
/// والمحتوى تحته. على الموبايل العنوان في الشريط العلوي،
/// فالإطار بيبقى مسافات بس.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.actions = const [],
    this.padding,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final List<Widget> actions;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final wide = AppBreakpoints.isDesktop(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (!wide) {
      return Padding(
        padding: padding ??
            const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s3,
              AppSpacing.s4,
              0,
            ),
        child: child,
      );
    }

    return Padding(
      padding: padding ??
          const EdgeInsets.fromLTRB(
            AppSpacing.s6,
            AppSpacing.s5,
            AppSpacing.s6,
            AppSpacing.s5,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      Text(title!, style: theme.textTheme.displaySmall),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (actions.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.s2),
                      actions[i],
                    ],
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// شريط أدوات صفحة: بحث وفلتر وعدّاد على اليمين، والإجراء الأساسي على الشمال.
class PageToolbar extends StatelessWidget {
  const PageToolbar({
    super.key,
    this.search,
    this.filters = const [],
    this.count,
    this.trailing = const [],
  });

  final Widget? search;
  final List<Widget> filters;
  final String? count;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = AppBreakpoints.isDesktop(context);

    final left = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final filter in filters) ...[
          filter,
          const SizedBox(width: AppSpacing.s2),
        ],
      ],
    );

    final countText = count == null
        ? const SizedBox.shrink()
        : Text(
            count!,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          );

    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (search != null) search!,
          if (search != null) const SizedBox(height: AppSpacing.s2),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: left,
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              countText,
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        if (search != null) SizedBox(width: 280, child: search),
        if (search != null) const SizedBox(width: AppSpacing.s2),
        left,
        const SizedBox(width: AppSpacing.s3),
        countText,
        const Spacer(),
        for (var i = 0; i < trailing.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s2),
          trailing[i],
        ],
      ],
    );
  }
}

/// شريحة فلتر صغيرة (الكل / نواقص / نقدي ...).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: 7,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 5),
                Text(
                  '$count',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected
                        ? scheme.onPrimary.withValues(alpha: 0.7)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
