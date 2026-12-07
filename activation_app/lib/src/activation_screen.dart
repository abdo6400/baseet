import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'activation_code.dart';
import 'key_vault.dart';
import 'theme.dart';

/// شاشة واحدة: كود الجهاز فوق، الزرار، وكود التفعيل تحت. أول تشغيل بس
/// بتعرض المفتاح العام مرة واحدة قبل ما تفتح الخانة.
class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key, required this.vault});

  final KeyVault vault;

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

enum _Phase { loading, firstRun, ready, failed }

class _ActivationScreenState extends State<ActivationScreen> {
  final TextEditingController _deviceController = TextEditingController();
  final FocusNode _deviceFocus = FocusNode();
  final GlobalKey _resultKey = GlobalKey();

  _Phase _phase = _Phase.loading;
  SimpleKeyPair? _keyPair;
  String _publicKey = '';
  String? _activationCode;
  DeviceCodeProblem? _problem;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _deviceController.dispose();
    _deviceFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final loaded = await SigningKey.loadOrCreate(widget.vault);
      final publicKey = await SigningKey.publicKeyBase32(loaded.keyPair);
      if (!mounted) return;
      setState(() {
        _keyPair = loaded.keyPair;
        _publicKey = publicKey;
        _phase = loaded.created ? _Phase.firstRun : _Phase.ready;
      });
      if (loaded.created == false) _focusField();
    } catch (_) {
      if (!mounted) return;
      setState(() => _phase = _Phase.failed);
    }
  }

  void _focusField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _phase == _Phase.ready) _deviceFocus.requestFocus();
    });
  }

  /// النسخ مش بيوقف الشاشة: لو الكليبورد اترفض، الكود لسه على الشاشة
  /// وبيتقدر يتحدد ويتنسخ بالإيد.
  void _copy(String text, String message) {
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _startAfterFirstRun() {
    unawaited(Clipboard.setData(ClipboardData(text: _publicKey)));
    setState(() => _phase = _Phase.ready);
    _focusField();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('المفتاح العام اتنسخ. ابعته للّي بيظبط بسيط.'),
        ),
      );
  }

  Future<void> _generate() async {
    if (_busy) return;
    final input = DeviceCodeInput.parse(_deviceController.text);
    if (!input.ok) {
      setState(() {
        _problem = input.problem;
        _activationCode = null;
      });
      _deviceFocus.requestFocus();
      return;
    }
    final keyPair = _keyPair;
    if (keyPair == null) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final raw = await ActivationSigner(keyPair).activationCodeFor(input.code);
      final grouped = groupCode(raw);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _activationCode = grouped;
      });
      unawaited(Clipboard.setData(ClipboardData(text: grouped)));
      // نقفل الكيبورد وننزل بالكود لمكانه، عشان يبان على طول من غير سكرول.
      _deviceFocus.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final resultContext = _resultKey.currentContext;
        if (resultContext == null) return;
        Scrollable.ensureVisible(
          resultContext,
          duration: const Duration(milliseconds: 200),
          alignment: 0,
        );
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('كود التفعيل اتنسخ. الصقه في واتساب.')),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('حصلت مشكلة والمفتاح ماردّش. جرّب تاني.'),
          ),
        );
    }
  }

  String? get _problemText => switch (_problem) {
    DeviceCodeProblem.empty => 'اكتب كود الجهاز اللي على شاشة التفعيل في بسيط.',
    DeviceCodeProblem.wrongLength =>
      'كود الجهاز ٨ حروف بالظبط. راجعه من شاشة التفعيل في بسيط.',
    DeviceCodeProblem.badLetters =>
      'فيه حرف مش زي اللي على الشاشة. راجع الكود حرف حرف.',
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أكواد التفعيل')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s5,
                AppSpacing.s4,
                AppSpacing.s5,
                AppSpacing.s6,
              ),
              children: switch (_phase) {
                _Phase.loading => const [
                  Padding(
                    padding: EdgeInsets.only(top: AppSpacing.s12),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                _Phase.failed => _failedView(context),
                _Phase.firstRun => _firstRunView(context),
                _Phase.ready => _readyView(context),
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: _phase == _Phase.ready ? _footer(context) : null,
    );
  }

  List<Widget> _failedView(BuildContext context) {
    final theme = Theme.of(context);
    return [
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('مش عارف يفتح المفتاح', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.s3),
            Text(
              'الموبايل ماقدرش يقرا المفتاح المحفوظ. اقفل البرنامج وافتحه تاني. '
              'لو حصل نفس الحاجة، متعملش أي حاجة تانية قبل ما تسأل اللي عملك البرنامج.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _firstRunView(BuildContext context) {
    final theme = Theme.of(context);
    return [
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'المفتاح اتولد على الموبايل ده',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              'البرنامج ولّد مفتاح التوقيع هنا على الموبايل، ومحفوظ مشفّر جوه الجهاز. '
              'المفتاح السري مش بيطلع من الموبايل ولا بيتبعت لأي حتة.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.s5),
            Text('المفتاح العام', style: theme.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.s2),
            _CodeBox(text: _publicKey, fontSize: 15, letterSpacing: 0.6),
            const SizedBox(height: AppSpacing.s2),
            Text(
              'ابعت السطر ده للّي بيظبط بسيط. من غيره الأكواد اللي تطلع من هنا مش هتتفعل.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            const _Warning(
              text:
                  'المفتاح السري موجود على الموبايل ده وبس. لو الموبايل ضاع أو '
                  'اتمسح من غير نسخة احتياطية، مش هينفع تعمل أكواد جديدة للنسخ '
                  'اللي اتباعت.',
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.s4),
      FilledButton(
        onPressed: _startAfterFirstRun,
        child: const Text('انسخ المفتاح وابدأ'),
      ),
    ];
  }

  List<Widget> _readyView(BuildContext context) {
    final theme = Theme.of(context);
    final hasText = _deviceController.text.trim().isNotEmpty;
    return [
      Text(
        'كود الجهاز اللي على شاشة التفعيل في بسيط',
        style: theme.textTheme.labelMedium,
      ),
      const SizedBox(height: AppSpacing.s2),
      TextField(
        controller: _deviceController,
        focusNode: _deviceFocus,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _generate(),
        onChanged: (_) {
          // أي تعديل في الكود بيلغي الكود القديم: مستحيل يتنسخ كود
          // لجهاز تاني من غير ما يدوس الزرار تاني.
          setState(() {
            _problem = null;
            _activationCode = null;
          });
        },
        style: theme.textTheme.headlineSmall?.copyWith(
          letterSpacing: 4,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'ABCD1234',
          hintStyle: theme.textTheme.headlineSmall?.copyWith(
            letterSpacing: 4,
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.45),
            fontWeight: FontWeight.w400,
          ),
          errorText: _problemText,
        ),
      ),
      const SizedBox(height: AppSpacing.s3),
      FilledButton(
        onPressed: _busy || !hasText ? null : _generate,
        child: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onPrimary,
                ),
              )
            : const Text('اعمل كود التفعيل'),
      ),
      if (_activationCode != null) ...[
        const SizedBox(height: AppSpacing.s5),
        _resultCard(context),
      ],
    ];
  }

  Widget _resultCard(BuildContext context) {
    final theme = Theme.of(context);
    return _Card(
      key: _resultKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('كود التفعيل', style: theme.textTheme.labelMedium),
              const SizedBox(width: AppSpacing.s2),
              const Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: AppColors.success,
              ),
              const Spacer(),
              Text(
                'جاهز',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          _CodeBox(
            text: _activationCode!,
            fontSize: 17,
            letterSpacing: 1.4,
            bold: true,
          ),
          const SizedBox(height: AppSpacing.s3),
          OutlinedButton.icon(
            onPressed: () => _copy(
              _activationCode!,
              'كود التفعيل اتنسخ تاني. الصقه في واتساب.',
            ),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('انسخ الكود تاني'),
          ),
          const SizedBox(height: AppSpacing.s3),
          Text(
            'الكود ده للجهاز ده وبس. لو غيّرت الجهاز، هات كود الجهاز الجديد واعمل كود تاني.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(BuildContext context) {
    // ارتفاع ثابت: Center لوحده بياخد طول الشاشة كلها في bottomNavigationBar
    // ويسيب الخانة والزرار من غير مساحة.
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 44,
        child: Center(
          child: TextButton(
            onPressed: () => _showPublicKey(context),
            child: const Text('المفتاح العام'),
          ),
        ),
      ),
    );
  }

  Future<void> _showPublicKey(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s5,
            0,
            AppSpacing.s5,
            AppSpacing.s6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المفتاح العام', style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.s2),
              Text(
                'ده المفتاح اللي بيظبط بسيط. المفتاح السري مش بيتعرض ومش بيطلع من الموبايل.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              _CodeBox(text: _publicKey, fontSize: 15, letterSpacing: 0.6),
              const SizedBox(height: AppSpacing.s4),
              OutlinedButton.icon(
                onPressed: () => _copy(_publicKey, 'المفتاح العام اتنسخ.'),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('انسخ المفتاح العام'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderTertiary),
      ),
      child: child,
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({
    required this.text,
    required this.fontSize,
    required this.letterSpacing,
    this.bold = false,
  });

  final String text;
  final double fontSize;
  final double letterSpacing;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.borderSecondary),
      ),
      child: SelectableText(
        text,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.left,
        style: TextStyle(
          fontFamily: AppType.fontFamily,
          fontSize: fontSize,
          height: 1.6,
          letterSpacing: letterSpacing,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: AppColors.onSurface,
        ),
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurface,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
