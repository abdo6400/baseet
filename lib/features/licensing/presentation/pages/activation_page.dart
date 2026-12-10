import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/core/common/widgets/brand_mark.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:baseet/features/licensing/domain/services/license_service.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// شاشة التفعيل: مهمة من خطوتين، مش نموذج.
///
/// الكتلة في نص الشاشة بعرض محدود: علامة البرنامج، والعنوان، وسطر شرح،
/// وبعده الخطوتين مرقمين. كود الجهاز هو البطل في الخطوة الأولى،
/// وكود التفعيل في التانية. الكلام كله بلغة المحل، ومفيش كلمة تقنية.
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
  bool _copied = false;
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
    // قاعدة البيانات بتتفتح أول مرة، فبنحاول كذا مرة بدل ما كود الجهاز
    // يفضل شرطة على الشاشة.
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final code = await service.deviceCode();
        final status = await service.status();
        if (!mounted) return;
        setState(() {
          _deviceCode = code;
          _already = status.state == LicenseState.activated;
        });
        return;
      } catch (_) {
        if (attempt == 2) return;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
  }

  Future<void> _copy() async {
    final code = _deviceCode;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    // بدل رسالة طايرة: سطر صغير ثابت تحت الكود بيقول اتعمل إيه.
    setState(() => _copied = true);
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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // على الموبايل الحواف بتضيق عشان الكتلة تاخد عرض الشاشة،
            // وعلى الشاشة العريضة الحواف واسعة والكتلة في النص.
            final compact = constraints.maxWidth < 600;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(
                      compact ? AppSpacing.s3 : AppSpacing.s6,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: _block(theme, scheme, compact),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _block(ThemeData theme, ColorScheme scheme, bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.s6 : AppSpacing.s8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandMark(size: 48)),
          const SizedBox(height: AppSpacing.s5),
          Text(
            'license.title'.lang,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            'license.intro'.lang,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          if (_done)
            _success(theme, scheme)
          else if (_already)
            _alreadyRow(theme, scheme)
          else ...[
            _stepLabel(theme, scheme, 'license.step_device'.lang),
            const SizedBox(height: AppSpacing.s3),
            _deviceRow(theme, scheme, compact),
            if (_copied) ...[
              const SizedBox(height: AppSpacing.s2),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.s1),
                  Text(
                    'license.copied'.lang,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.s6),
            _stepLabel(theme, scheme, 'license.step_code'.lang),
            const SizedBox(height: AppSpacing.s3),
            // العنوان فوق الخانة كفاية، فمفيش عنوان جواها.
            TextField(
              controller: _controller,
              focusNode: _focus,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: theme.textTheme.bodyLarge?.copyWith(letterSpacing: 1),
              decoration: InputDecoration(
                hintText: 'license.code_hint'.lang,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.s4,
                ),
                border: _fieldBorder(scheme, false),
                enabledBorder: _fieldBorder(scheme, false),
                focusedBorder: _fieldBorder(scheme, true),
              ),
            ),
            // سطر الخطأ تحت الخانة، على نفس حرف النص اللي جواها.
            if (_errorText != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AppSpacing.s1,
                  start: AppSpacing.s3,
                ),
                child: Text(
                  _errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.s5),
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
          ],
          const SizedBox(height: AppSpacing.s3),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(
                'license.not_now'.lang,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// إطار الخانة: أحمر لما فيه خطأ، وأخضر لما تكون شغالة عليها.
  OutlineInputBorder _fieldBorder(ColorScheme scheme, bool focused) {
    final hasError = _errorText != null;
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: BorderSide(
        color: hasError
            ? scheme.error
            : (focused ? scheme.primary : scheme.outline),
        width: hasError ? 2 : 1,
      ),
    );
  }

  Widget _stepLabel(ThemeData theme, ColorScheme scheme, String text) {
    return Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  /// كود الجهاز هو البطل: كبير وواضح، وزر النسخ جنبه مش رابط في الطرف.
  Widget _deviceRow(ThemeData theme, ColorScheme scheme, bool compact) {
    final code = SelectableText(
      _deviceCode ?? '—',
      textDirection: TextDirection.ltr,
      style: theme.textTheme.displaySmall?.copyWith(
        fontSize: compact ? 24 : 28,
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: compact ? 3 : 4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final copy = OutlinedButton.icon(
      onPressed: _deviceCode == null ? null : _copy,
      icon: const Icon(Icons.copy_all_outlined, size: 18),
      label: Text('license.copy_code'.lang),
    );
    // لو الضيق مايسمحش إن الزر يبقى جنب الكود، بينزل تحته بدل ما يتزق.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 320) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              code,
              const SizedBox(height: AppSpacing.s3),
              copy,
            ],
          );
        }
        // الزر جنب الكود على طول، مش في الطرف التاني من الكتلة.
        return Row(
          children: [
            Flexible(child: code),
            const SizedBox(width: AppSpacing.s3),
            copy,
          ],
        );
      },
    );
  }

  Widget _success(ThemeData theme, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.check_circle_outline, size: 48, color: scheme.primary),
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
                color: scheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _alreadyRow(ThemeData theme, ColorScheme scheme) {
    return Row(
      children: [
        Icon(Icons.verified_outlined, color: scheme.primary),
        const SizedBox(width: AppSpacing.s2),
        Expanded(
          child: Text(
            'license.already'.lang,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
