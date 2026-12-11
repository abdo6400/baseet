import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/brand_mark.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';
import 'package:baseet/core/theme/tokens/app_semantic_colors.dart';
import 'package:baseet/features/notifications/presentation/widgets/notifications_bell.dart';
import 'package:baseet/features/shifts/presentation/cubits/shifts_cubit.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_session_cubit.dart';

/// هل الـ bloc ده متاح في الشجرة؟ (بعض الشاشات بتتبني لوحدها في الاختبارات.)
bool hasBloc<T extends StateStreamableSource<Object?>>(BuildContext context) {
  try {
    context.read<T>();
    return true;
  } catch (_) {
    return false;
  }
}

/// الشريط العلوي للديسكتوب: عنوان الصفحة، إجراءاتها، وحالة الوردية.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.headlineLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const Spacer(),
          ...actions,
          if (actions.isNotEmpty)
            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
              color: scheme.outlineVariant,
            ),
          const ShiftChip(),
          const SizedBox(width: AppSpacing.s2),
          const NotificationsBell(),
          const SizedBox(width: AppSpacing.s2),
          const _StaffAvatar(),
        ],
      ),
    );
  }
}

/// شريط الموبايل: علامة البرنامج، والجرس، والموظف.
class AppMobileBar extends StatelessWidget {
  const AppMobileBar({super.key, this.shopName});

  final String? shopName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      color: scheme.surface,
      child: Row(
        children: [
          BrandLockup(size: 32, subtitle: shopName),
          const Spacer(),
          const NotificationsBell(),
          const SizedBox(width: AppSpacing.s1),
          const _StaffAvatar(),
        ],
      ),
    );
  }
}

/// وردية مفتوحة ولا لأ — بتبان من أي شاشة.
class ShiftChip extends StatelessWidget {
  const ShiftChip({super.key});

  @override
  Widget build(BuildContext context) {
    if (!hasBloc<ShiftsCubit>(context)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return BlocBuilder<ShiftsCubit, ShiftsState>(
      builder: (context, state) {
        final open = state.hasOpenShift;
        final success = AppSemanticColors.of(context).success;
        final color = open ? success : scheme.onSurfaceVariant;
        return Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            color: open
                ? success.withValues(alpha: 0.10)
                : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: open
                  ? success.withValues(alpha: 0.28)
                  : scheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                open ? 'وردية مفتوحة' : 'مفيش وردية',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StaffAvatar extends StatelessWidget {
  const _StaffAvatar();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    var name = 'صاحب المحل';
    if (hasBloc<StaffSessionCubit>(context)) {
      final staff = context.watch<StaffSessionCubit>().state.staff;
      if (staff != null && staff.name.trim().isNotEmpty) {
        name = staff.name.trim();
      }
    }

    return Tooltip(
      message: name,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          shape: BoxShape.circle,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Text(
          name.characters.first,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// سطر إجراءات صفحة على الديسكتوب: زر أساسي + أزرار ثانوية.
class PageActions extends StatelessWidget {
  const PageActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s2),
          children[i],
        ],
      ],
    );
  }
}

/// زر أيقونة صغير للشريط العلوي وأدوات الصفحات.
class AppIconAction extends StatelessWidget {
  const AppIconAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final dynamic icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onPressed,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Center(
            child: AppIcon(icon, size: 18, color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
