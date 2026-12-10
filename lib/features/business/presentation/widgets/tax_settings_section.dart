import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/extensions/translation_extension.dart';

import '../cubits/tax_settings_cubit.dart';

/// الضريبة: مفتاح تشغيل/قفل + النسبة. بتتحسب على الفاتورة والمرتجع.
class TaxSettingsSection extends StatefulWidget {
  const TaxSettingsSection({super.key});

  @override
  State<TaxSettingsSection> createState() => _TaxSettingsSectionState();
}

class _TaxSettingsSectionState extends State<TaxSettingsSection> {
  final _rate = TextEditingController();

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<TaxSettingsCubit, TaxSettingsState>(
      builder: (context, state) {
        // بنملا الخانة أول مرة بس، عشان ما نمسحش اللي بيكتبه.
        if (_rate.text.isEmpty && state.settings.ratePercent > 0) {
          _rate.text = state.settings.ratePercent.toString();
        }
        // عمود الفورم بنفس عرض بيانات المحل، عشان الخانات القصيرة
        // ما تتمطش على عرض الصفحة كله.
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'tax.settings_title'.lang,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'tax.settings_hint'.lang,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: state.settings.enabled,
                  title: Text('tax.enabled'.lang),
                  onChanged: state.busy
                      ? null
                      : (value) => context.read<TaxSettingsCubit>().save(
                            enabled: value,
                            ratePercent: state.settings.ratePercent,
                          ),
                ),
                TextField(
                  controller: _rate,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'tax.rate'.lang,
                    suffixText: '%',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton(
                      onPressed: state.busy
                          ? null
                          : () {
                              final rate =
                                  double.tryParse(_rate.text.trim()) ?? 0;
                              context.read<TaxSettingsCubit>().save(
                                    enabled: state.settings.enabled,
                                    ratePercent: rate,
                                  );
                            },
                      child: Text('simple.save_tax'.lang),
                    ),
                    const SizedBox(width: 12),
                    if (state.saved) Text('simple.saved'.lang),
                    if (state.error != null) Text(state.error!.lang),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
