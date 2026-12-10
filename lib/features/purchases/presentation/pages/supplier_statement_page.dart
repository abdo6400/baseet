import 'package:baseet/core/common/breakpoints.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/supplier_statement.dart';
import '../cubits/supplier_statement_cubit.dart';

import 'package:baseet/core/utils/money.dart';

/// كشف حساب المورد: كل فاتورة شراء وكل دفعة، والرصيد بعدها.
class SupplierStatementPage extends StatelessWidget {
  const SupplierStatementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('purchases.statement_title'.lang),
        actions: [
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<SupplierStatementCubit>().load(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: AppSpacing.s2),
        ],
      ),
      body: BlocBuilder<SupplierStatementCubit, SupplierStatementState>(
        builder: (context, state) {
          final statement = state.statement;
          if (statement == null) {
            return Center(
              child: state.loading
                  ? const CircularProgressIndicator()
                  : Text(state.error?.lang ?? 'common_empty'.lang),
            );
          }
          final wide = AppBreakpoints.isDesktop(context);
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
                  _Header(statement: statement),
                  const SizedBox(height: AppSpacing.s4),
                  if (statement.entries.isEmpty)
                    _Note(text: 'purchases.statement_empty'.lang)
                  else if (wide)
                    SizedBox(
                      height: (72.0 + statement.entries.length * 52).clamp(
                        180.0,
                        420.0,
                      ),
                      child: AppDataTable(
                        columns: [
                          AppTableColumn(label: 'purchases.date'.lang, flex: 2),
                          AppTableColumn(
                            label: 'purchases.movement'.lang,
                            flex: 2,
                          ),
                          AppTableColumn(
                            label: 'purchases.number'.lang,
                            flex: 2,
                          ),
                          AppTableColumn(
                            label: 'purchases.debit'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                          AppTableColumn(
                            label: 'purchases.credit'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                          AppTableColumn(
                            label: 'purchases.balance'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                        ],
                        rows: [
                          for (final entry in statement.entries)
                            [
                              Text(_date(entry.date)),
                              Text(
                                entry.isPayment
                                    ? 'purchases.movement_payment'.lang
                                    : 'purchases.movement_purchase'.lang,
                              ),
                              Text(
                                entry.reference.isEmpty ? '—' : entry.reference,
                              ),
                              Text(
                                entry.isPayment ? '—' : entry.amount.money,
                                textAlign: TextAlign.end,
                              ),
                              Text(
                                entry.isPayment ? entry.amount.money : '—',
                                textAlign: TextAlign.end,
                              ),
                              Text(
                                entry.balanceAfter.money,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final entry in statement.entries)
                          _EntryCard(entry: entry),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _date(DateTime d) =>
      '${d.year}/${d.month.toString().padLeft(2, '0')}/'
      '${d.day.toString().padLeft(2, '0')}';
}

class _Header extends StatelessWidget {
  final SupplierStatement statement;
  const _Header({required this.statement});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            statement.supplierName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (statement.phone != null && statement.phone!.isNotEmpty)
            Text(
              statement.phone!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: AppSpacing.s3),
          Row(
            children: [
              Expanded(
                child: _Tile(
                  label: 'purchases.total_purchases'.lang,
                  value: statement.totalPurchases.money,
                  tone: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: _Tile(
                  label: 'purchases.total_paid'.lang,
                  value: statement.totalPayments.money,
                  tone: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: _Tile(
                  label: 'purchases.owed'.lang,
                  value: statement.totalDebt.money,
                  tone: theme.colorScheme.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  final Color tone;
  const _Tile({required this.label, required this.value, required this.tone});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: tone,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  const _Note({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final SupplierStatementEntry entry;
  const _EntryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = entry.isPayment
        ? theme.colorScheme.primary
        : theme.colorScheme.error;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s2),
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.isPayment
                      ? 'purchases.movement_payment'.lang
                      : 'purchases.movement_purchase'.lang,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${SupplierStatementPage._date(entry.date)}'
                  '${entry.reference.isEmpty ? '' : ' · ${entry.reference}'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.isPayment ? '-' : '+'}${entry.amount.money}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tone,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${'purchases.balance'.lang} ${entry.balanceAfter.money}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
