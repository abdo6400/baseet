import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/widgets/button/app_button.dart';
import 'package:baseet/core/common/widgets/desktop/editor_overlay.dart';
import 'package:baseet/core/common/widgets/form/app_text_field.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/staff_draft.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/entities/staff_permission.dart';
import '../../domain/entities/staff_role.dart';
import '../cubits/staff_cubit.dart';

/// إضافة/تعديل موظف: الاسم والدور والصلاحيات والرقم السري.
Future<bool> showStaffEditor(BuildContext context, {StaffMember? staff}) async {
  final saved = await showEditorOverlay<bool>(
    context,
    maxWidth: 640,
    child: StaffEditorDialog(staff: staff),
  );
  return saved ?? false;
}

class StaffEditorDialog extends StatefulWidget {
  const StaffEditorDialog({super.key, this.staff});
  final StaffMember? staff;

  @override
  State<StaffEditorDialog> createState() => _StaffEditorDialogState();
}

class _StaffEditorDialogState extends State<StaffEditorDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.staff?.name ?? '',
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.staff?.phone ?? '',
  );
  final TextEditingController _pin = TextEditingController();

  late StaffRole _role = widget.staff?.role ?? StaffRole.cashier;
  late Set<StaffPermission> _permissions =
      widget.staff?.permissions.isNotEmpty == true
      ? {...widget.staff!.permissions}
      : {...StaffRole.cashier.defaultPermissions};
  late bool _isActive = widget.staff?.isActive ?? true;
  String? _error;
  bool _busy = false;

  bool get _isNew => widget.staff == null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _setRole(StaffRole role) {
    setState(() {
      _role = role;
      _permissions = {...role.defaultPermissions};
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final draft = StaffDraft(
      id: widget.staff?.id,
      name: _name.text,
      role: _role,
      permissions: _permissions,
      pin: _pin.text.trim().isEmpty ? null : _pin.text.trim(),
      phone: _phone.text,
      isActive: _isActive,
    );
    final ok = await context.read<StaffCubit>().save(draft);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    final state = context.read<StaffCubit>().state;
    setState(() {
      _busy = false;
      _error = state.error ?? 'common_error';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s5,
            AppSpacing.s4,
            AppSpacing.s4,
            AppSpacing.s2,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  (_isNew ? 'staff.add' : 'staff.edit').lang,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _name,
                  label: 'staff.name'.lang,
                  autofocus: true,
                ),
                const SizedBox(height: AppSpacing.s3),
                AppTextField(
                  controller: _phone,
                  label: 'staff.phone'.lang,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.s3),
                Text(
                  'staff.role'.lang,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.s2),
                Wrap(
                  spacing: AppSpacing.s2,
                  children: [
                    for (final role in StaffRole.values)
                      ChoiceChip(
                        label: Text(role.labelKey.lang),
                        selected: _role == role,
                        onSelected: (_) => _setRole(role),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s3),
                AppTextField(
                  controller: _pin,
                  label: 'staff.pin'.lang,
                  hint: _isNew ? 'staff.pin_hint' : 'staff.pin_keep_hint',
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: AppSpacing.s4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'staff.permissions'.lang,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_role.hasEverything)
                      Text(
                        'staff.owner_all'.lang,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s2),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: [
                      for (final permission in StaffPermission.values)
                        CheckboxListTile(
                          dense: true,
                          value:
                              _role.hasEverything ||
                              _permissions.contains(permission),
                          onChanged: _role.hasEverything
                              ? null
                              : (value) => setState(() {
                                  if (value == true) {
                                    _permissions.add(permission);
                                  } else {
                                    _permissions.remove(permission);
                                  }
                                }),
                          title: Text(permission.labelKey.lang),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s2),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('staff.active'.lang),
                  subtitle: Text('staff.active_hint'.lang),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.s2),
                  Text(
                    _error!.lang,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text('common_cancel'.lang),
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                flex: 2,
                child: AppButton(
                  text: 'common_save'.lang,
                  isLoading: _busy,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
