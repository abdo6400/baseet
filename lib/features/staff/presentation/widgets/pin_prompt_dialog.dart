import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/staff_member.dart';
import '../cubits/staff_session_cubit.dart';

/// بيطلب الرقم السري للموظف ويتأكد منه. الموظف اللي من غير رقم سري بيعدي.
/// بيرجع true لو الرقم صح.
Future<bool> askStaffPin(BuildContext context, StaffMember staff) async {
  if (!staff.hasPin) return true;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PinPromptDialog(staff: staff),
  );
  return result ?? false;
}

class _PinPromptDialog extends StatefulWidget {
  const _PinPromptDialog({required this.staff});
  final StaffMember staff;

  @override
  State<_PinPromptDialog> createState() => _PinPromptDialogState();
}

class _PinPromptDialogState extends State<_PinPromptDialog> {
  final TextEditingController _pin = TextEditingController();
  bool _busy = false;
  bool _wrong = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _wrong = false;
    });
    final ok = await context.read<StaffSessionCubit>().verify(
          widget.staff.id,
          _pin.text.trim(),
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _wrong = true;
      _pin.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text('staff.pin_title'.lang),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'staff.pin_for'.trArgs(args: [widget.staff.name]),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.s3),
            TextField(
              controller: _pin,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, letterSpacing: 8),
              decoration: InputDecoration(
                counterText: '',
                errorText: _wrong ? 'staff.pin_wrong'.lang : null,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('common_cancel'.lang),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text('common_confirm'.lang),
        ),
      ],
    );
  }
}
