import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/core/utils/strings_manager.dart';

import '../../domain/entities/shift.dart';
import '../cubits/shift_detail_cubit.dart';

/// تفاصيل الوردية: الدرج، المبيعات، والفاتورة فاتورة.
class ShiftDetailPage extends StatefulWidget {
  const ShiftDetailPage({super.key, required this.shift});
  final Shift shift;

  @override
  State<ShiftDetailPage> createState() => _ShiftDetailPageState();
}

class _ShiftDetailPageState extends State<ShiftDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<ShiftDetailCubit>().load(widget.shift.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = AppBreakpoints.isDesktop(context);
    final shift = widget.shift;

    return Scaffold(
      appBar: AppBar(
        title: Text('shift.detail_title'.lang),
        actions: [
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () =>
                context.read<ShiftDetailCubit>().load(widget.shift.id),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: AppSpacing.s2),
        ],
      ),
      body: BlocBuilder<ShiftDetailCubit, ShiftDetailState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null) {
            return AppErrorState(
              message: state.error!.lang,
              onRetry: () =>
                  context.read<ShiftDetailCubit>().load(widget.shift.id),
            );
          }
          final totals = state.totals;
          final expected = totals.expectedCash(shift.openingCash);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.s4),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shift.staffName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatArabicDate(shift.openedAt)} · '
                          '${formatArabicTime(shift.openedAt)}'
                          '${shift.closedAt == null ? '' : ' ← ${formatArabicTime(shift.closedAt!)}'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  Wrap(
                    spacing: AppSpacing.s3,
                    runSpacing: AppSpacing.s3,
                    children: [
                      _Tile(
                        'shift.invoices'.lang,
                        arabicNumber(totals.invoiceCount),
                      ),
                      _Tile('shift.sales_total'.lang, totals.salesTotal.money),
                      _Tile('shift.cash_sales'.lang, totals.cashSales.money),
                      _Tile('shift.card_sales'.lang, totals.cardSales.money),
                      _Tile(
                        'shift.credit_sales'.lang,
                        totals.creditSales.money,
                      ),
                      _Tile(
                        'shift.debt_collected'.lang,
                        totals.debtCollected.money,
                      ),
                      _Tile(
                        'shift.cash_refunds'.lang,
                        totals.cashRefunds.money,
                      ),
                      _Tile('shift.expected_cash'.lang, expected.money),
                      if (shift.countedCash != null)
                        _Tile(
                          'shift.counted_cash'.lang,
                          shift.countedCash!.money,
                        ),
                      if (shift.difference != null)
                        _Tile('shift.difference'.lang, shift.difference!.money),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'shift.invoices_list'.lang,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  if (state.invoices.isEmpty)
                    SizedBox(
                      height: 200,
                      child: AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: StringsManager.commonEmpty.lang,
                      ),
                    )
                  else if (wide)
                    AppDataTable(
                      fillHeight: false,
                      columns: [
                        AppTableColumn(label: 'sales.invoice'.lang, flex: 2),
                        AppTableColumn(label: 'shift.items'.lang, flex: 5),
                        AppTableColumn(
                          label: 'sales.method'.lang,
                          flex: 2,
                          align: TextAlign.center,
                        ),
                        AppTableColumn(
                          label: 'pos_total'.lang,
                          flex: 2,
                          align: TextAlign.end,
                        ),
                        AppTableColumn(
                          label: 'shift.time'.lang,
                          flex: 2,
                          align: TextAlign.end,
                        ),
                      ],
                      rows: [
                        for (final invoice in state.invoices)
                          [
                            Text(invoice.number),
                            Text(
                              invoice.itemsSummary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(_methodLabel(invoice.paymentMethod)),
                            Text(invoice.total.money, textAlign: TextAlign.end),
                            Text(
                              formatArabicTime(invoice.at),
                              textAlign: TextAlign.end,
                            ),
                          ],
                      ],
                    )
                  else
                    Column(
                      children: [
                        for (final invoice in state.invoices)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(invoice.number),
                            subtitle: Text(
                              invoice.itemsSummary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(invoice.total.money),
                          ),
                      ],
                    ),
                  const SizedBox(height: AppSpacing.s6),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _methodLabel(String method) => switch (method) {
        'card' => 'checkout_card'.lang,
        'debt' => 'checkout_debt'.lang,
        _ => 'checkout_cash'.lang,
      };
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 190,
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
