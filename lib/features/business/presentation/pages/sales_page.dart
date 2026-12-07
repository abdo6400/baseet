import 'package:baseet/core/common/breakpoints.dart';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';
import 'package:baseet/features/printing/presentation/print_preview_page.dart';
import '../../domain/entities/business_data.dart';
import '../cubits/business_cubit.dart';

/// المبيعات السابقة: فاتورة فاتورة، وبالضغط عليها يبان نص الفاتورة اللي
/// بيتطبع أو يتنسخ. على الديسكتوب جدول، وعلى الموبايل كروت.
class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

  String receipt(SaleRecord sale) => [
        '${'simple.invoice'.lang} ${sale.number}',
        sale.date.toLocal().toString(),
        if (sale.customer != null) sale.customer!,
        ...sale.lines.map((line) =>
            '${line.name} × ${line.quantity} = ${(line.price * line.quantity).toStringAsFixed(2)}'),
        '${'simple.total'.lang}: ${sale.total.toStringAsFixed(2)}',
        '${'simple.paid'.lang}: ${sale.paid.toStringAsFixed(2)}',
        '${'simple.remaining'.lang}: ${sale.remaining.toStringAsFixed(2)}',
      ].join('\n');

  /// بيفتح معاينة الطباعة للفاتورة: نفس الورقة اللي الطابعة هتطلعها،
  /// ومعاها زرار الطباعة الحرارية وحفظ PDF.
  void _showInvoice(BuildContext context, SaleRecord sale) {
    final data = context.read<BusinessCubit>().state.data;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrintPreviewPage(
          orderId: sale.id,
          document: InvoiceDocument.fromSale(
            sale,
            storeName: data.storeName,
            storePhone: data.storePhone,
            storeAddress: data.storeAddress,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('simple.invoices'.lang),
        actions: [
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<BusinessCubit>().load(),
            icon: AppIcon(AppIcons.refresh),
          ),
        ],
      ),
      body: BlocBuilder<BusinessCubit, BusinessState>(
        builder: (context, state) {
          final sales = state.data.sales;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1200 : 960),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s4,
                  AppSpacing.s3,
                  AppSpacing.s4,
                  wide ? AppSpacing.s4 : 96,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'simple.invoices_hint'.lang,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Text(
                          '${sales.length} ${'simple.invoice'.lang}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    if (state.loading && sales.isEmpty)
                      const SizedBox(height: 320, child: AppLoadingState()),
                    if (state.error != null)
                      SizedBox(
                        height: 240,
                        child: AppErrorState(
                          message: state.error!.lang,
                          onRetry: () => context.read<BusinessCubit>().load(),
                        ),
                      ),
                    Expanded(
                      child: sales.isEmpty
                          ? AppEmptyState(
                              icon: AppIcons.receipt,
                              title: 'simple.no_invoices'.lang,
                              subtitle: 'simple.invoices_hint'.lang,
                            )
                          : wide
                              ? _SalesTable(
                                  sales: sales,
                                  onTap: (sale) => _showInvoice(context, sale),
                                )
                              : _SalesCards(
                                  sales: sales,
                                  onTap: (sale) => _showInvoice(context, sale),
                                ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SalesTable extends StatelessWidget {
  final List<SaleRecord> sales;
  final ValueChanged<SaleRecord> onTap;
  const _SalesTable({required this.sales, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final money = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: [ui.FontFeature.tabularFigures()],
    );
    return AppDataTable(
      onRowTap: (index) => onTap(sales[index]),
      columns: const [
        AppTableColumn(label: 'رقم الفاتورة', flex: 3),
        AppTableColumn(label: 'العميل', flex: 4),
        AppTableColumn(label: 'التاريخ', flex: 3),
        AppTableColumn(label: 'الأصناف', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'الإجمالي', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'المدفوع', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'المتبقي', flex: 2, align: TextAlign.end),
      ],
      rows: [
        for (final sale in sales)
          [
            Text(
              sale.number,
              maxLines: 1,
              style: money,
            ),
            Text(
              sale.customer ?? 'simple.cash_customer'.lang,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              sale.date.toLocal().toString().substring(0, 16),
              maxLines: 1,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text('${sale.lines.length}', maxLines: 1, style: money),
            Text(sale.total.toStringAsFixed(2), maxLines: 1, style: money),
            Text(sale.paid.toStringAsFixed(2), maxLines: 1, style: money),
            Text(
              sale.remaining.toStringAsFixed(2),
              maxLines: 1,
              style: money?.copyWith(
                color: sale.remaining > 0
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
      ],
    );
  }
}

class _SalesCards extends StatelessWidget {
  final List<SaleRecord> sales;
  final ValueChanged<SaleRecord> onTap;
  const _SalesCards({required this.sales, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      itemCount: sales.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s2),
      itemBuilder: (context, index) {
        final sale = sales[index];
        return Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: () => onTap(sale),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s3,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sale.customer ?? 'simple.cash_customer'.lang,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${sale.number} · ${sale.lines.length} ${'simple.items'.lang}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${sale.total.toStringAsFixed(2)} ${'pos_currency'.lang}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                      if (sale.remaining > 0)
                        Text(
                          '${'simple.remaining'.lang} ${sale.remaining.toStringAsFixed(2)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
