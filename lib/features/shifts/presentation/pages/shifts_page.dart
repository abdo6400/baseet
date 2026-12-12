import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/kit/page_frame.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:baseet/core/common/widgets/button/app_button.dart';
import 'package:baseet/core/common/widgets/button/app_outlined_button.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/money.dart';

import '../../domain/entities/shift.dart';
import '../cubits/shifts_cubit.dart';
import '../widgets/close_shift_dialog.dart';
import '../widgets/open_shift_dialog.dart';

/// الورديات: الوردية المفتوحة دلوقتي، والورديات اللي اتقفلت بأرقامها.
class ShiftsPage extends StatefulWidget {
  const ShiftsPage({super.key});

  @override
  State<ShiftsPage> createState() => _ShiftsPageState();
}

class _ShiftsPageState extends State<ShiftsPage> {
  @override
  void initState() {
    super.initState();
    context.read<ShiftsCubit>().load();
  }

  Future<void> _open() async {
    final opened = await showOpenShiftDialog(context);
    if (opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('shift.opened_done'.lang)));
    }
  }

  Future<void> _close(Shift shift, ShiftTotals totals) async {
    final closed = await showCloseShiftDialog(
      context,
      shift: shift,
      totals: totals,
    );
    if (closed && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('shift.closed_done'.lang)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text('shift.title'.lang),
              actions: [
                IconButton(
                  tooltip: 'simple.refresh'.lang,
                  onPressed: () => context.read<ShiftsCubit>().load(),
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: AppSpacing.s2),
              ],
            ),
      body: PageFrame(
        title: 'الورديات',
        subtitle: 'فتح وقفل الدرج ومتابعة الفروق',
        actions: [],
        child: BlocConsumer<ShiftsCubit, ShiftsState>(
          listenWhen: (previous, current) => current.error != previous.error,
          listener: (context, state) {
            if (state.error != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(state.error!.lang)));
            }
          },
          builder: (context, state) {
            if (state.status == ShiftsStatus.loading && state.history.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            final current = state.current;
            final history = state.history.where((s) => !s.isOpen).toList();

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  children: [
                    if (current == null || !current.isOpen)
                      _NoShiftCard(onOpen: _open)
                    else
                      _CurrentShiftCard(
                        shift: current,
                        totals: state.currentTotals,
                        onClose: () => _close(current, state.currentTotals),
                        onDetails: () => context.push(
                          AppRoutes.shiftDetailPath(current.id),
                          extra: current,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s5),
                    Text(
                      'shift.history'.lang,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppSpacing.s2),
                    if (history.isEmpty)
                      SizedBox(
                        height: 220,
                        child: AppEmptyState(
                          icon: Icons.history,
                          title: 'shift.no_history'.lang,
                        ),
                      )
                    else if (wide)
                      AppDataTable(
                        fillHeight: false,
                        onRowTap: (index) => context.push(
                          AppRoutes.shiftDetailPath(history[index].id),
                          extra: history[index],
                        ),
                        columns: [
                          AppTableColumn(label: 'shift.staff'.lang, flex: 3),
                          AppTableColumn(
                              label: 'shift.opened_at'.lang, flex: 3),
                          AppTableColumn(
                              label: 'shift.closed_at'.lang, flex: 3),
                          AppTableColumn(
                            label: 'shift.counted_cash'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                          AppTableColumn(
                            label: 'shift.difference'.lang,
                            flex: 2,
                            align: TextAlign.end,
                          ),
                        ],
                        rows: [
                          for (final shift in history)
                            [
                              Text(shift.staffName),
                              Text(
                                '${formatArabicDate(shift.openedAt)} '
                                '${formatArabicTime(shift.openedAt)}',
                              ),
                              Text(
                                shift.closedAt == null
                                    ? '—'
                                    : '${formatArabicDate(shift.closedAt!)} '
                                        '${formatArabicTime(shift.closedAt!)}',
                              ),
                              Text(
                                (shift.countedCash ?? 0).money,
                                textAlign: TextAlign.end,
                              ),
                              Text(
                                (shift.difference ?? 0).money,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: (shift.difference ?? 0) == 0
                                      ? null
                                      : Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                        ],
                      )
                    else
                      Column(
                        children: [
                          for (final shift in history)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(shift.staffName),
                              subtitle: Text(
                                '${formatArabicDate(shift.openedAt)} · '
                                'جرد ${(shift.countedCash ?? 0).money}',
                              ),
                              trailing: Text((shift.difference ?? 0).money),
                              onTap: () => context.push(
                                AppRoutes.shiftDetailPath(shift.id),
                                extra: shift,
                              ),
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
      ),
    );
  }
}

class _NoShiftCard extends StatelessWidget {
  const _NoShiftCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.point_of_sale_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.s2),
              Text(
                'shift.none_open'.lang,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            'shift.none_open_hint'.lang,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          AppButton(
            text: 'shift.open_action'.lang,
            icon: Icons.play_arrow_rounded,
            onPressed: onOpen,
            width: 220,
          ),
        ],
      ),
    );
  }
}

class _CurrentShiftCard extends StatelessWidget {
  const _CurrentShiftCard({
    required this.shift,
    required this.totals,
    required this.onClose,
    required this.onDetails,
  });

  final Shift shift;
  final ShiftTotals totals;
  final VoidCallback onClose;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expected = totals.expectedCash(shift.openingCash);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s5),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  'shift.open_now'.lang,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Text(
                shift.staffName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '${formatArabicTime(shift.openedAt)} · '
                '${formatArabicDate(shift.openedAt)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s3,
            runSpacing: AppSpacing.s3,
            children: [
              _Figure('shift.opening_cash'.lang, shift.openingCash.money),
              _Figure('shift.invoices'.lang, arabicNumber(totals.invoiceCount)),
              _Figure('shift.sales_total'.lang, totals.salesTotal.money),
              _Figure('shift.cash_in'.lang, totals.cashIn.money),
              _Figure('shift.cash_refunds'.lang, totals.cashOut.money),
              _Figure('shift.expected_cash'.lang, expected.money, strong: true),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          Row(
            children: [
              AppOutlinedButton(
                text: 'shift.details'.lang,
                icon: Icons.receipt_long_outlined,
                onPressed: onDetails,
              ),
              const SizedBox(width: AppSpacing.s3),
              AppButton(
                text: 'shift.close_action'.lang,
                icon: Icons.lock_outline,
                onPressed: onClose,
                width: 180,
                height: 46,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, {this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 160,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: strong ? 18 : 15,
              fontWeight: FontWeight.w800,
              color: strong ? theme.colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
