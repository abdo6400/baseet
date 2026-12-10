import 'package:baseet/core/common/breakpoints.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/stock_movement.dart';
import '../cubits/stock_movements/stock_movements_cubit.dart';

/// سجل حركة المخزون: كل حبة دخلت أو خرجت، والرصيد بقى كام بعدها.
class StockMovementsPage extends StatelessWidget {
  const StockMovementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('stock.title'.lang),
        actions: [
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<StockMovementsCubit>().load(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: AppSpacing.s2),
        ],
      ),
      body: BlocConsumer<StockMovementsCubit, StockMovementsState>(
        listenWhen: (previous, current) => current.error != previous.error,
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.error!.lang)));
          }
        },
        builder: (context, state) {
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
                  _SummaryRow(totalIn: state.totalIn, totalOut: state.totalOut),
                  const SizedBox(height: AppSpacing.s4),
                  _ProductFilter(state: state),
                  const SizedBox(height: AppSpacing.s3),
                  if (state.movements.isEmpty)
                    _EmptyNote(
                      text: state.loading
                          ? 'stock.loading'.lang
                          : 'stock.empty'.lang,
                    )
                  else if (wide)
                    _TableBox(
                      rows: state.movements.length,
                      child: AppDataTable(
                        columns: [
                          AppTableColumn(label: 'stock.product'.lang, flex: 3),
                          AppTableColumn(label: 'stock.reason'.lang, flex: 2),
                          AppTableColumn(
                            label: 'stock.quantity'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                          AppTableColumn(
                            label: 'stock.balance_after'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                          AppTableColumn(
                            label: 'stock.reference'.lang,
                            flex: 2,
                          ),
                          AppTableColumn(label: 'stock.date'.lang, flex: 2),
                        ],
                        rows: [
                          for (final movement in state.movements)
                            [
                              Text(movement.productName),
                              Text(_reasonLabel(movement.reason)),
                              // الأرقام بالاتجاه الطبيعي عشان الإشارة تطلع الأول.
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  _signed(movement),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    color: movement.isIn
                                        ? _inColor(context)
                                        : Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${movement.balanceAfter}',
                                textAlign: TextAlign.end,
                              ),
                              Text(movement.referenceNumber),
                              Text(_date(movement.createdAt)),
                            ],
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final movement in state.movements)
                          _MovementCard(movement: movement),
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

  static Color _inColor(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  static String _signed(StockMovement movement) =>
      movement.isIn ? '+${movement.quantity}' : '${movement.quantity}';

  static String _reasonLabel(String reason) {
    const known = {'sale', 'return', 'purchase'};
    return known.contains(reason) ? 'stock.reason_$reason'.lang : reason;
  }

  static String _date(DateTime d) =>
      '${d.year}/${d.month.toString().padLeft(2, '0')}/'
      '${d.day.toString().padLeft(2, '0')}';
}

/// الجدول محتاج ارتفاع محدود وهو جوه قايمة بتسكرول.
class _TableBox extends StatelessWidget {
  final int rows;
  final Widget child;
  const _TableBox({required this.rows, required this.child});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: (72.0 + rows * 52).clamp(180.0, 420.0), child: child);
}

/// فلتر الصنف: كل الأصناف أو صنف واحد.
class _ProductFilter extends StatelessWidget {
  final StockMovementsState state;
  const _ProductFilter({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // الفلتر كلمة واحدة، فما يتمطش على عرض الصفحة.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: AppSpacing.s1,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: state.productId,
              isExpanded: true,
              hint: Text('stock.all_products'.lang),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text('stock.all_products'.lang),
                ),
                for (final product in state.products)
                  DropdownMenuItem<String?>(
                    value: product.id,
                    child: Text(product.name),
                  ),
              ],
              onChanged: (value) =>
                  context.read<StockMovementsCubit>().load(productId: value),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final int totalIn;
  final int totalOut;
  const _SummaryRow({required this.totalIn, required this.totalOut});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'stock.total_in'.lang,
            value: totalIn == 0 ? '0' : '+$totalIn',
            tone: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: _SummaryTile(
            label: 'stock.total_out'.lang,
            value: totalOut == 0 ? '0' : '-$totalOut',
            tone: theme.colorScheme.error,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color tone;
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.tone,
  });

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
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.s1),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: tone,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  final String text;
  const _EmptyNote({required this.text});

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

class _MovementCard extends StatelessWidget {
  final StockMovement movement;
  const _MovementCard({required this.movement});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = movement.isIn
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
                  movement.productName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${StockMovementsPage._reasonLabel(movement.reason)} · '
                  '${movement.referenceNumber} · '
                  '${StockMovementsPage._date(movement.createdAt)}',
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
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  StockMovementsPage._signed(movement),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${'stock.balance_after'.lang} ${movement.balanceAfter}',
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
