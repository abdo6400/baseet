import 'package:baseet/core/common/breakpoints.dart';

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_semantic_colors.dart';
import 'package:baseet/core/common/widgets/kit/app_card.dart';
import 'package:baseet/core/common/widgets/kit/page_frame.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/reports/domain/entities/report_period.dart';

import '../blocs/reports/reports_bloc.dart';
import '../blocs/reports/reports_event.dart';
import '../blocs/reports/reports_state.dart';

import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/reports/domain/entities/report_summary_entity.dart';

/// التقارير: فترة في الهيدر، والأرقام الأساسية فوق، وأكثر المنتجات مبيعًا تحت.
/// على الديسكتوب الأرقام بتقف جنب بعض والتفاصيل في عمودين.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  @override
  void initState() {
    super.initState();
    context.read<ReportsBloc>().add(const LoadReportsSummaryEvent());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              automaticallyImplyLeading: false,
              title: Text('simple.reports'.lang),
              actions: [
                IconButton(
                  tooltip: 'eod.title'.lang,
                  onPressed: () => context.push(AppRoutes.endOfDay),
                  icon: const Icon(Icons.today_outlined),
                ),
                IconButton(
                  tooltip: 'tax.report_title'.lang,
                  onPressed: () => context.push(AppRoutes.taxReport),
                  icon: const Icon(Icons.percent),
                ),
                IconButton(
                  tooltip: 'simple.refresh'.lang,
                  onPressed: () => context.read<ReportsBloc>().add(
                        const LoadReportsSummaryEvent(),
                      ),
                  icon: AppIcon(AppIcons.refresh),
                ),
              ],
            ),
      body: PageFrame(
        title: 'التقارير',
        subtitle: 'ملخص الفترة والأصناف الأكثر بيعًا',
        actions: [
          OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.endOfDay),
              icon: const AppIcon(AppIcons.receipt, size: 17),
              label: Text('eod.title'.lang)),
          FilledButton.icon(
              onPressed: () => context.push(AppRoutes.taxReport),
              icon: const AppIcon(AppIcons.percent, size: 17),
              label: Text('tax.report_title'.lang))
        ],
        child: BlocBuilder<ReportsBloc, ReportsState>(
          builder: (context, state) {
            final summary = state.summary;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1200 : 960),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.s4,
                    AppSpacing.s3,
                    AppSpacing.s4,
                    wide ? AppSpacing.s4 : 96,
                  ),
                  children: [
                    Row(
                      children: [
                        for (final period in ReportPeriod.values) ...[
                          ChoiceChip(
                            label: Text('simple.period_${period.name}'.lang),
                            selected: period == state.period,
                            onSelected: (_) => context.read<ReportsBloc>().add(
                                  LoadReportsSummaryEvent(period: period),
                                ),
                          ),
                          const SizedBox(width: AppSpacing.s2),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    if (state.status == ReportsStatus.loading &&
                        summary == null)
                      const SizedBox(height: 320, child: AppLoadingState()),
                    if (state.errorMessage != null)
                      SizedBox(
                        height: 240,
                        child: AppErrorState(
                          message: state.errorMessage!.lang,
                          onRetry: () => context.read<ReportsBloc>().add(
                                const LoadReportsSummaryEvent(),
                              ),
                        ),
                      ),
                    if (summary != null) ...[
                      _Stats(summary: summary, wide: wide),
                      const SizedBox(height: AppSpacing.s4),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _TopProducts(summary: summary, wide: true),
                            ),
                            const SizedBox(width: AppSpacing.s4),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _InfoRow(
                                    label: 'simple.invoice_count'.lang,
                                    value: '${summary.totalInvoicesCount}',
                                  ),
                                  const SizedBox(height: AppSpacing.s2),
                                  Text(
                                    'simple.profit_hint'.lang,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _TopProducts(summary: summary, wide: false),
                        const SizedBox(height: AppSpacing.s3),
                        _InfoRow(
                          label: 'simple.invoice_count'.lang,
                          value: '${summary.totalInvoicesCount}',
                        ),
                        const SizedBox(height: AppSpacing.s2),
                        Text(
                          'simple.profit_hint'.lang,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  final ReportSummaryEntity summary;
  final bool wide;
  const _Stats({required this.summary, required this.wide});

  @override
  Widget build(BuildContext context) {
    final colors = AppSemanticColors.of(context);
    final tiles = [
      StatBlock(
        label: 'simple.total_sales'.lang,
        value: MoneyText(summary.totalSales, size: 22),
        icon: AppIcons.pos,
        compact: true,
      ),
      StatBlock(
        label: 'simple.cash_sales'.lang,
        value: MoneyText(summary.cashSales, size: 22),
        icon: AppIcons.payments,
        tone: StatTone.success,
        compact: true,
      ),
      StatBlock(
        label: 'simple.credit_sales'.lang,
        value: MoneyText(summary.debtSales, size: 22),
        icon: AppIcons.wallet,
        tone: StatTone.danger,
        compact: true,
      ),
      StatBlock(
        label: 'simple.returns_total'.lang,
        value: MoneyText(summary.returnsTotal, size: 22),
        icon: AppIcons.receipt,
        tone: StatTone.warning,
        compact: true,
      ),
      StatBlock(
        label: 'simple.estimated_profit'.lang,
        value: MoneyText(
          summary.netProfit,
          size: 22,
          color: colors.success,
        ),
        icon: AppIcons.trendingUp,
        tone: StatTone.success,
        compact: true,
      ),
    ];
    if (!wide) {
      return Column(
        children: [
          for (final tile in tiles) ...[
            tile,
            const SizedBox(height: AppSpacing.s2),
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.s3),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

class _TopProducts extends StatelessWidget {
  final ReportSummaryEntity summary;
  final bool wide;
  const _TopProducts({required this.summary, required this.wide});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final products = summary.topProducts as List<dynamic>;
    if (products.isEmpty) {
      return Text('simple.no_invoices'.lang);
    }
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('simple.top_products'.lang, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.s2),
          for (final product in products)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
              child: Row(
                children: [
                  Expanded(child: Text(product.productName as String)),
                  Text(
                    '${product.soldQuantity} ${'simple.sold_units'.lang}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Text(
                    (product.totalRevenue as double).money,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return SizedBox(
      height: 320,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('simple.top_products'.lang, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.s2),
          Expanded(
            child: AppDataTable(
              columns: const [
                AppTableColumn(label: 'المنتج', flex: 5),
                AppTableColumn(label: 'الكمية', flex: 2, align: TextAlign.end),
                AppTableColumn(label: 'الإيراد', flex: 2, align: TextAlign.end),
              ],
              rows: [
                for (final product in products)
                  [
                    Text(
                      product.productName as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      product.soldQuantity.toString(),
                      maxLines: 1,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      (product.totalRevenue as double).money,
                      maxLines: 1,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
