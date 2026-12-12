import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/kit/page_frame.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:baseet/core/common/widgets/button/app_button.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/staff_member.dart';
import '../cubits/staff_cubit.dart';
import '../cubits/staff_session_cubit.dart';
import '../widgets/pin_prompt_dialog.dart';
import '../widgets/staff_editor_dialog.dart';

/// الموظفين والصلاحيات: مين بيشتغل على البرنامج، وكل واحد مسموح له بإيه.
class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  @override
  void initState() {
    super.initState();
    context.read<StaffCubit>().load();
  }

  Future<void> _add() async {
    final saved = await showStaffEditor(context);
    if (saved && mounted) context.read<StaffSessionCubit>().load();
  }

  Future<void> _edit(StaffMember staff) async {
    final saved = await showStaffEditor(context, staff: staff);
    if (saved && mounted) context.read<StaffSessionCubit>().load();
  }

  Future<void> _delete(StaffMember staff) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('staff.delete_title'.lang),
        content: Text('staff.delete_body'.trArgs(args: [staff.name])),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text('common_cancel'.lang),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text('common_delete'.lang),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await context.read<StaffCubit>().remove(staff.id);
    if (!mounted) return;
    if (!ok) {
      final error = context.read<StaffCubit>().state.error ?? 'common_error';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.lang)));
    }
  }

  /// دخول موظف تاني على الجهاز: الرقم السري بتاعه، وبعدها هو اللي بيبيع.
  Future<void> _signIn(StaffMember staff) async {
    final ok = await askStaffPin(context, staff);
    if (!ok || !mounted) return;
    final switched = await context.read<StaffSessionCubit>().switchTo(staff.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          switched
              ? 'staff.signed_in'.trArgs(args: [staff.name])
              : 'common_error'.lang,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text('staff.title'.lang),
              actions: [
                IconButton(
                  tooltip: 'staff.add'.lang,
                  onPressed: _add,
                  icon: const Icon(Icons.person_add_alt_1),
                ),
                const SizedBox(width: AppSpacing.s2),
              ],
            ),
      body: PageFrame(
        title: 'الموظفين',
        subtitle: 'الأدوار والصلاحيات ومين شغال على الجهاز',
        actions: [],
        child: BlocBuilder<StaffCubit, StaffState>(
          builder: (context, state) {
            if (state.status == StaffStatus.loading && state.staff.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: state.staff.isEmpty
                    ? AppEmptyState(
                        icon: Icons.people_outline,
                        title: 'staff.empty'.lang,
                        action: AppButton(
                          text: 'staff.add'.lang,
                          onPressed: _add,
                          width: 220,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.s4),
                        itemCount: state.staff.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.s2),
                        itemBuilder: (context, index) {
                          final staff = state.staff[index];
                          return _StaffCard(
                            staff: staff,
                            wide: wide,
                            onEdit: () => _edit(staff),
                            onDelete: () => _delete(staff),
                            onSignIn: () => _signIn(staff),
                          );
                        },
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.staff,
    required this.wide,
    required this.onEdit,
    required this.onDelete,
    required this.onSignIn,
  });

  final StaffMember staff;
  final bool wide;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = context.watch<StaffSessionCubit>().state.staff;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: scheme.primary.withValues(alpha: 0.12),
            child: Text(
              staff.name.isEmpty ? '؟' : staff.name.substring(0, 1),
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      staff.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _Badge(
                      text: staff.role.labelKey.lang,
                      tone: scheme.primary,
                    ),
                    if (staff.hasPin)
                      _Badge(text: 'staff.has_pin'.lang, tone: scheme.tertiary),
                    if (!staff.isActive)
                      _Badge(text: 'staff.inactive'.lang, tone: scheme.error),
                    if (current?.id == staff.id)
                      _Badge(
                        text: 'staff.current'.lang,
                        tone: scheme.secondary,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  staff.isOwner
                      ? 'staff.owner_all'.lang
                      : 'staff.permission_count'.trArgs(
                          args: ['${staff.permissions.length}'],
                        ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (wide && current?.id != staff.id && staff.isActive)
            TextButton.icon(
              onPressed: onSignIn,
              icon: const Icon(Icons.login, size: 18),
              label: Text('staff.sign_in'.lang),
            ),
          IconButton(
            tooltip: 'common_edit'.lang,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'common_delete'.lang,
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, color: scheme.error),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.tone});
  final String text;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: tone,
        ),
      ),
    );
  }
}
