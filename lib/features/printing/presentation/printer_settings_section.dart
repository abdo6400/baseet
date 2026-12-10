import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/features/printing/services/printer_settings.dart';
import 'package:baseet/features/printing/services/thermal_printer.dart';

/// إعدادات الطابعة الحرارية على الشبكة: عنوانها وبورتها، واختبار اتصال حقيقي
/// بيقول للمستخدم نتيجة المحاولة (نجح / فشل ولية).
class PrinterSettingsSection extends StatefulWidget {
  const PrinterSettingsSection({super.key});

  @override
  State<PrinterSettingsSection> createState() => _PrinterSettingsSectionState();
}

class _PrinterSettingsSectionState extends State<PrinterSettingsSection> {
  final TextEditingController _host = TextEditingController();
  final TextEditingController _port = TextEditingController(
    text: '${PrinterSettings.defaultPort}',
  );
  bool _busy = false;
  PrintResult? _result;

  @override
  void initState() {
    super.initState();
    PrinterSettings.load().then((value) {
      if (!mounted) return;
      setState(() {
        _host.text = value.$1;
        _port.text = '${value.$2}';
      });
    });
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    super.dispose();
  }

  int get _portValue =>
      int.tryParse(_port.text.trim()) ?? PrinterSettings.defaultPort;

  Future<void> _save() async {
    await PrinterSettings.save(host: _host.text, port: _portValue);
    if (!mounted) return;
    setState(() => _result = const PrintResult.success(0));
  }

  Future<void> _test() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    await PrinterSettings.save(host: _host.text, port: _portValue);
    final result = await const ThermalPrinter().testConnection(
      host: _host.text,
      port: _portValue,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('simple.printer_title'.lang, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'simple.printer_hint'.lang,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _host,
                decoration: InputDecoration(
                  labelText: 'simple.printer_ip'.lang,
                  hintText: '192.168.1.50',
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 120,
              child: TextField(
                controller: _port,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'simple.printer_port'.lang,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            FilledButton(
              onPressed: _busy ? null : _test,
              child: Text('simple.printer_test'.lang),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: _busy ? null : _save,
              child: Text('simple.save'.lang),
            ),
            const Spacer(),
            if (_busy)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        if (result != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color:
                  (result.ok
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error)
                      .withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  result.ok ? Icons.check_circle : Icons.error_outline,
                  size: 18,
                  color: result.ok
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.ok
                        ? 'simple.printer_test_ok'.lang
                        : (result.message ?? ''),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
