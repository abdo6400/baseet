import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/app_stat_tile.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/report_period.dart';
import '../cubits/tax_report_cubit.dart';

import 'package:baseet/core/utils/money.dart';

/// تقرير الضريبة لوحده: اللي اتجمع على الفواتير، واللي رجع مع المرتجعات.
class TaxReportPage extends StatelessWidget {
  const TaxReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('tax.report_title'.lang)),
      body: BlocConsumer<TaxReportCubit, TaxReportState>(
        listenWhen: (previous, current) => current.error != previous.error,
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.error!.lang)));
          }
        },
        builder: (context, state) {
          final theme = Theme.of(context);
          final wide = MediaQuery.sizeOf(context).width >= 900;
          final summary = state.summary;
          final tiles = [
            AppStatTile(
              label: 'tax.taxable_sales'.lang,
              value: summary.taxableSales.money,
              icon: Icons.receipt_long_outlined,
            ),
            AppStatTile(
              label: 'tax.collected'.lang,
              value: summary.taxCollected.money,
              icon: Icons.percent,
            ),
            AppStatTile(
              label: 'tax.returns'.lang,
              value: summary.taxOnReturns.money,
              icon: Icons.assignment_return_outlined,
              tone: AppStatTone.debt,
            ),
            AppStatTile(
              label: 'tax.net'.lang,
              value: summary.netTax.money,
              icon: Icons.account_balance_outlined,
            ),
          ];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s4,
                  AppSpacing.s3,
                  AppSpacing.s4,
                  AppSpacing.s6,
                ),
                children: [
                  Wrap(
                    spacing: AppSpacing.s2,
                    children: [
                      for (final period in ReportPeriod.values)
                        ChoiceChip(
                          label: Text('simple.period_${period.name}'.lang),
                          selected: state.period == period,
                          onSelected: (_) => context
                              .read<TaxReportCubit>()
                              .load(period: period),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.s3),
                          Expanded(child: tiles[i]),
                        ],
                      ],
                    )
                  else
                    Column(
                      children: [
                        for (final tile in tiles) ...[
                          tile,
                          const SizedBox(height: AppSpacing.s2),
                        ],
                      ],
                    ),
                  const SizedBox(height: AppSpacing.s4),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'tax.report_hint'.lang,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.s2),
                        Text(
                          '${'tax.invoices'.lang}: ${summary.invoicesCount} · '
                          '${'simple.returns_total'.lang}: ${summary.returnsCount}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (summary.isEmpty) ...[
                          const SizedBox(height: AppSpacing.s2),
                          Text(
                            'tax.empty'.lang,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
