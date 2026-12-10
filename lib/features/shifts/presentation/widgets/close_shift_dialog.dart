import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/widgets/button/app_button.dart';
import 'package:baseet/core/common/widgets/form/app_text_field.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_session_cubit.dart';

import '../../domain/entities/shift.dart';
import '../cubits/shifts_cubit.dart';

/// إقفال الوردية: الأرقام المتوقعة، الجرد الفعلي، والفرق بينهم.
Future<bool> showCloseShiftDialog(
  BuildContext context, {
  required Shift shift,
  required ShiftTotals totals,
}) async {
  final closed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _CloseShiftDialog(shift: shift, totals: totals),
  );
  return closed ?? false;
}

class _CloseShiftDialog extends StatefulWidget {
  const _CloseShiftDialog({required this.shift, required this.totals});
  final Shift shift;
  final ShiftTotals totals;

  @override
  State<_CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends State<_CloseShiftDialog> {
  final TextEditingController _counted = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  bool _busy = false;
  String? _error;

  double get _expected => widget.totals.expectedCash(widget.shift.openingCash);

  double? get _countedValue {
    final text = _counted.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  double? get _difference {
    final counted = _countedValue;
    if (counted == null) return null;
    return Money.round(counted - _expected);
  }

  @override
  void dispose() {
    _counted.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_busy) return;
    final counted = _countedValue;
    if (counted == null) {
      setState(() => _error = 'shift.error_counted');
      return;
    }
    final staff = context.read<StaffSessionCubit>().state.staff;
    setState(() {
      _busy = true;
      _error = null;
    });
    final closed = await context.read<ShiftsCubit>().closeCurrent(
          countedCash: counted,
          closedById: staff?.id ?? widget.shift.staffId,
          closedByName: staff?.name ?? widget.shift.staffName,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
    if (!mounted) return;
    if (closed != null) {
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
    final scheme = theme.colorScheme;
    final difference = _difference;

    Widget row(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s1),
          child: Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        );

    return AlertDialog(
      title: Text('shift.close'.lang),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.s3),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  children: [
                    row(
                      'shift.opening_cash'.lang,
                      widget.shift.openingCash.money,
                    ),
                    row('shift.cash_sales'.lang, widget.totals.cashSales.money),
                    row(
                      'shift.down_payments'.lang,
                      widget.totals.downPayments.money,
                    ),
                    row(
                      'shift.debt_collected'.lang,
                      widget.totals.debtCollected.money,
                    ),
                    row(
                      'shift.cash_refunds'.lang,
                      widget.totals.cashRefunds.money,
                      color: scheme.error,
                    ),
                    const Divider(),
                    row('shift.expected_cash'.lang, _expected.money),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              AppTextField(
                controller: _counted,
                label: 'shift.counted_cash'.lang,
                hint: _expected.toStringAsFixed(0),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.s2),
              if (difference != null)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s3),
                  decoration: BoxDecoration(
                    color: (difference == 0 ? scheme.primary : scheme.error)
                        .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: row(
                    difference == 0
                        ? 'shift.no_difference'.lang
                        : (difference > 0
                            ? 'shift.over'.lang
                            : 'shift.short'.lang),
                    difference.money,
                    color: difference == 0 ? scheme.primary : scheme.error,
                  ),
                ),
              const SizedBox(height: AppSpacing.s3),
              AppTextField(
                controller: _notes,
                label: 'shift.notes'.lang,
                maxLines: 2,
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(_error!.lang, style: TextStyle(color: scheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('common_cancel'.lang),
        ),
        AppButton(
          text: 'shift.close_action'.lang,
          isLoading: _busy,
          onPressed: _close,
          width: 160,
          height: 42,
        ),
      ],
    );
  }
}
