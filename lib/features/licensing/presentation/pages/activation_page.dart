import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:baseet/features/licensing/domain/services/license_service.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// شاشة التفعيل: كود الجهاز فوق، وخانة كود التفعيل تحت.
/// الكلام كله بلغة المحل، ومفيش أي كلمة تقنية.
class ActivationPage extends StatefulWidget {
  const ActivationPage({super.key});

  @override
  State<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends State<ActivationPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _deviceCode;
  bool _busy = false;
  bool _done = false;
  bool _already = false;
  ActivationFailure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final service = sl<LicenseService>();
    final code = await service.deviceCode();
    final status = await service.status();
    if (!mounted) return;
    setState(() {
      _deviceCode = code;
      _already = status.state == LicenseState.activated;
    });
  }

  Future<void> _copy() async {
    final code = _deviceCode;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('license.copied'.lang)));
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      final failure = await sl<LicenseService>().activate(_controller.text);
      if (!mounted) return;
      if (failure == null) {
        await context.read<LicenseCubit>().refresh();
        if (!mounted) return;
        setState(() {
          _busy = false;
          _done = true;
        });
        return;
      }
      setState(() {
        _busy = false;
        _failure = failure;
      });
      _focus.requestFocus();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = null;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('license.err_generic'.lang)));
    }
  }

  String? get _errorText => switch (_failure) {
        ActivationFailure.empty => 'license.err_empty'.lang,
        ActivationFailure.incomplete => 'license.err_incomplete'.lang,
        ActivationFailure.notOurs => 'license.err_not_ours'.lang,
        ActivationFailure.otherDevice => 'license.err_other_device'.lang,
        ActivationFailure.notConfigured => 'license.err_not_configured'.lang,
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('license.title'.lang)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.s5),
            children: [
              if (_done) _successCard(context, theme),
              if (_already && !_done) _alreadyCard(theme),
              if (!_done && !_already) ...[
                Text(
                  'license.intro'.lang,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.s5),
                _deviceCodeCard(theme, scheme),
                const SizedBox(height: AppSpacing.s5),
                TextField(
                  controller: _controller,
                  focusNode: _focus,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  style: theme.textTheme.bodyLarge?.copyWith(letterSpacing: 1),
                  decoration: InputDecoration(
                    labelText: 'license.code_label'.lang,
                    hintText: 'license.code_hint'.lang,
                    errorText: _errorText,
                    errorMaxLines: 3,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            'license.activate_action'.lang,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s2),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text('license.not_now'.lang),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _deviceCodeCard(ThemeData theme, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'license.device_code_label'.lang,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.s2),
          Row(
            children: [
              Text(
                _deviceCode ?? '—',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _deviceCode == null ? null : _copy,
                icon: const Icon(Icons.copy_all_outlined, size: 18),
                label: Text('license.copy_code'.lang),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _successCard(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.check_circle_outline,
            size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: AppSpacing.s3),
        Text(
          'license.success'.lang,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.s5),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(
              'license.ok'.lang,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _alreadyCard(ThemeData theme) {
    return Row(
      children: [
        Icon(Icons.verified_outlined, color: theme.colorScheme.primary),
        const SizedBox(width: AppSpacing.s2),
        Expanded(
          child:
              Text('license.already'.lang, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}
