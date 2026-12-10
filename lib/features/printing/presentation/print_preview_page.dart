import 'package:baseet/core/common/breakpoints.dart';

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';
import 'package:baseet/features/printing/services/esc_pos_raster.dart';
import 'package:baseet/features/printing/services/invoice_pdf_service.dart';
import 'package:baseet/features/printing/services/printer_settings.dart';
import 'package:baseet/features/printing/services/receipt_raster_service.dart';
import 'package:baseet/features/printing/services/thermal_printer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';
import 'package:baseet/features/returns/presentation/cubits/returns_cubit.dart';
import 'package:baseet/features/returns/presentation/pages/return_page.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:baseet/features/staff/presentation/staff_gate.dart';
import 'package:baseet/features/staff/domain/entities/staff_permission.dart';

/// معاينة الطباعة: الفاتورة زي ما هتطلع من الطابعة الحرارية بالظبط،
/// بنفس اللي بيتطبع (نفس الرسم اللي بيتحول لبايتات ESC/POS)، وقبله
/// زرار الطباعة وزرار حفظ PDF.
class PrintPreviewPage extends StatefulWidget {
  const PrintPreviewPage({super.key, required this.document, this.orderId});

  final InvoiceDocument document;

  /// معرّف الفاتورة المحفوظة، وبيظهر بيه زرار المرتجع.
  final String? orderId;

  @override
  State<PrintPreviewPage> createState() => _PrintPreviewPageState();
}

class _PrintPreviewPageState extends State<PrintPreviewPage> {
  final List<ui.Image> _pages = [];
  bool _loading = true;
  String? _loadError;
  bool _printing = false;
  bool _savingPdf = false;
  PrintResult? _result;
  String? _pdfPath;

  @override
  void initState() {
    super.initState();
    _loadPages();
  }

  @override
  void dispose() {
    for (final page in _pages) {
      page.dispose();
    }
    super.dispose();
  }

  /// بنرسم صفحات الإيصال مرة واحدة ونعرضها ونطبعها من نفس الرسم.
  Future<void> _loadPages() async {
    try {
      final images = await const ReceiptRasterService().renderPages(
        widget.document,
      );
      if (!mounted) {
        for (final image in images) {
          image.dispose();
        }
        return;
      }
      setState(() {
        _pages
          ..clear()
          ..addAll(images);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = '$error';
      });
    }
  }

  Future<void> _print() async {
    setState(() {
      _printing = true;
      _result = null;
    });
    final (host, port) = await PrinterSettings.load();
    if (host.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _printing = false;
        _result = PrintResult.failure('simple.printer_not_set'.lang);
      });
      return;
    }

    final bytes = await _escPosBytes();
    final result = await const ThermalPrinter().printBytes(
      bytes,
      host: host,
      port: port,
    );
    if (!mounted) return;
    setState(() {
      _printing = false;
      _result = result;
    });
  }

  /// كل صفحة بتترسم صورة أبيض وأسود وتتحول لبايتات الطابعة، ونبعتها ورا بعض.
  Future<Uint8List> _escPosBytes() async {
    final builder = BytesBuilder(copy: false);
    for (final page in _pages) {
      builder.add(await const EscPosRaster().encode(page));
    }
    return builder.takeBytes();
  }

  Future<void> _savePdf() async {
    setState(() {
      _savingPdf = true;
      _result = null;
      _pdfPath = null;
    });
    try {
      final bytes = await const InvoicePdfService().build(widget.document);
      final fileName = 'invoice-${widget.document.invoiceNumber}.pdf';
      try {
        await Printing.sharePdf(bytes: bytes, filename: fileName);
        if (!mounted) return;
        setState(() => _savingPdf = false);
      } catch (_) {
        // على ويندوز المشاركة مش مدعومة، فبنحفظ الملف ونقول مكانه.
        final dir = await _documentsDir();
        final file = File('${dir.path}/$fileName');
        await file.writeAsBytes(bytes);
        if (!mounted) return;
        setState(() {
          _savingPdf = false;
          _pdfPath = file.path;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _savingPdf = false;
        _result = PrintResult.failure('$error');
      });
    }
  }

  Future<Directory> _documentsDir() async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      return Directory.systemTemp;
    }
  }

  /// بيفتح شاشة المرتجع، وبعد ما ترجع بيحدّث بيانات المحل.
  Future<void> _openReturn(BuildContext context) async {
    // المرتجع بيحرك فلوس ومخزون، فمحتاج صلاحية مرتجعات.
    if (!await ensurePermission(context, StaffPermission.returns)) return;
    if (!context.mounted) return;
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<Object?>(
        builder: (_) => BlocProvider<ReturnsCubit>(
          create: (_) => sl<ReturnsCubit>(),
          child: ReturnPage(
            document: widget.document,
            orderId: widget.orderId!,
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (saved != null) {
      await context.read<BusinessCubit>().load();
      if (context.mounted) Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.colorScheme.surface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('simple.print_preview'.lang),
            Text(
              '${'simple.invoice'.lang} ${widget.document.invoiceNumber}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          if (widget.orderId != null)
            TextButton(
              onPressed: () => _openReturn(context),
              child: Text('simple.return_title'.lang),
            ),
          IconButton(
            tooltip: 'simple.close'.lang,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const AppIcon(AppIcons.close),
          ),
          const SizedBox(width: AppSpacing.s2),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _loadError != null
                    ? Center(child: Text(_loadError!))
                    : _pagesView(theme, wide),
          ),
          _actionsBar(theme, wide),
        ],
      ),
    );
  }

  Widget _pagesView(ThemeData theme, bool wide) {
    final width = wide ? 520.0 : MediaQuery.sizeOf(context).width * 0.86;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s5,
      ),
      child: Column(
        children: [
          Text(
            'simple.print_preview_hint'.lang,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          for (var i = 0; i < _pages.length; i++) ...[
            _paper(_pages[i], width),
            if (_pages.length > 1) ...[
              const SizedBox(height: AppSpacing.s2),
              Text(
                '${'simple.print_page'.lang} ${i + 1} / ${_pages.length}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (i != _pages.length - 1) const SizedBox(height: AppSpacing.s5),
          ],
        ],
      ),
    );
  }

  /// ورقة بيضاء بنسبة أبعاد الرسم نفسه، عشان اللي بيشوفه هو اللي بيتطبع.
  Widget _paper(ui.Image page, double width) {
    final height = width * page.height / page.width;
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: RawImage(image: page, fit: BoxFit.fill),
    );
  }

  Widget _actionsBar(ThemeData theme, bool wide) {
    final result = _result;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (result != null) ...[
                    _resultBanner(theme, result),
                    const SizedBox(height: AppSpacing.s3),
                  ],
                  if (_pdfPath != null) ...[
                    _resultBanner(
                      theme,
                      PrintResult.failure(
                        '${'simple.pdf_saved'.lang}: $_pdfPath',
                      ),
                      ok: true,
                    ),
                    const SizedBox(height: AppSpacing.s3),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _printing || _loading ? null : _print,
                          icon: _printing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const AppIcon(AppIcons.printer, size: 20),
                          label: Text(
                            _printing
                                ? 'simple.printing'.lang
                                : 'simple.print_thermal'.lang,
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ),
                      if (wide) const SizedBox(width: AppSpacing.s3),
                      if (wide)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _savingPdf || _loading ? null : _savePdf,
                            icon: const AppIcon(AppIcons.receipt, size: 20),
                            label: Text('simple.print_pdf'.lang),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!wide) ...[
                    const SizedBox(height: AppSpacing.s2),
                    OutlinedButton.icon(
                      onPressed: _savingPdf || _loading ? null : _savePdf,
                      icon: const AppIcon(AppIcons.receipt, size: 20),
                      label: Text('simple.print_pdf'.lang),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultBanner(ThemeData theme, PrintResult result, {bool? ok}) {
    final success = ok ?? result.ok;
    final color = success ? theme.colorScheme.primary : theme.colorScheme.error;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          AppIcon(
            success ? AppIcons.check : AppIcons.warning,
            size: 18,
            color: color,
          ),
          const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: Text(
              success ? 'simple.print_sent'.lang : (result.message ?? ''),
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
