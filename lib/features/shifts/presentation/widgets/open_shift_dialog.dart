import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/widgets/button/app_button.dart';
import 'package:baseet/core/common/widgets/form/app_text_field.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_session_cubit.dart';

import '../cubits/shifts_cubit.dart';

/// فتح وردية: رصيد الدرج اللي بيبدأ بيه الكاشير.
///
/// الكاشير اللي على الجهاز هو صاحب الوردية، ولو عايز يفتحها باسم حد تاني
/// يبدّل الموظف الأول من شاشة الموظفين.
Future<bool> showOpenShiftDialog(BuildContext context) async {
  final opened = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _OpenShiftDialog(),
  );
  return opened ?? false;
}

class _OpenShiftDialog extends StatefulWidget {
  const _OpenShiftDialog();

  @override
  State<_OpenShiftDialog> createState() => _OpenShiftDialogState();
}

class _OpenShiftDialogState extends State<_OpenShiftDialog> {
  final TextEditingController _cash = TextEditingController(text: '0');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    final staff = context.read<StaffSessionCubit>().state.staff;
    if (staff == null) {
      setState(() => _error = 'shift.error_staff');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await context.read<ShiftsCubit>().open(
          staffId: staff.id,
          staffName: staff.name,
          openingCash: double.tryParse(_cash.text.trim()) ?? 0,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = context.read<ShiftsCubit>().state.error ?? 'common_error';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final staff = context.watch<StaffSessionCubit>().state.staff;
    return AlertDialog(
      title: Text('shift.open'.lang),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'shift.open_body'.trArgs(args: [staff?.name ?? '—']),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.s4),
            AppTextField(
              controller: _cash,
              label: 'shift.opening_cash'.lang,
              hint: '0',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              autofocus: true,
              onSubmitted: (_) => _open(),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('common_cancel'.lang),
        ),
        AppButton(
          text: 'shift.open_action'.lang,
          isLoading: _busy,
          onPressed: _open,
          width: 150,
          height: 42,
        ),
      ],
    );
  }
}
