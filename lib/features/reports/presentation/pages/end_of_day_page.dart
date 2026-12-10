import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/services/csv_saver.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/csv_builder.dart';
import 'package:baseet/core/utils/money.dart';

import '../../domain/entities/end_of_day_report.dart';
import '../cubits/end_of_day_cubit.dart';

/// تقرير آخر اليوم في شاشة واحدة: المبيعات بطرق الدفع، المرتجعات،
/// المشتريات، الدرج، الورديات، ومين باع إيه.
class EndOfDayPage extends StatefulWidget {
  const EndOfDayPage({super.key});

  @override
  State<EndOfDayPage> createState() => _EndOfDayPageState();
}

class _EndOfDayPageState extends State<EndOfDayPage> {
  @override
  void initState() {
    super.initState();
    context.read<EndOfDayCubit>().load();
  }

  Future<void> _export(EndOfDayReport report) async {
    final rows = <List<Object?>>[
      ['صافي المبيعات', CsvBuilder.number(report.netSales)],
      ['إجمالي المبيعات', CsvBuilder.number(report.salesTotal)],
      ['عدد الفواتير', report.invoiceCount],
      ['متوسط الفاتورة', CsvBuilder.number(report.averageInvoice)],
      ['مبيعات نقدية', CsvBuilder.number(report.cashSales)],
      ['مبيعات بطاقة', CsvBuilder.number(report.cardSales)],
      ['دفعات مقدمة على الآجل', CsvBuilder.number(report.downPayments)],
      ['آجل غير محصّل', CsvBuilder.number(report.creditSales)],
      ['تحصيل ديون', CsvBuilder.number(report.debtCollected)],
      ['مرتجعات', CsvBuilder.number(report.returnsTotal)],
      ['نقد مرتجع', CsvBuilder.number(report.cashRefunds)],
      ['ضريبة محصّلة', CsvBuilder.number(report.taxCollected)],
      ['ربح صافي', CsvBuilder.number(report.netProfit)],
      ['مشتريات', CsvBuilder.number(report.purchasesTotal)],
      ['سداد موردين', CsvBuilder.number(report.supplierPayments)],
      ['إجمالي ديون العملاء', CsvBuilder.number(report.totalDebt)],
      [],
      [
        'الوردية',
        'الموظف',
        'من',
        'إلى',
        'فواتير',
        'مبيعات',
        'متوقع',
        'جرد',
        'فرق',
      ],
      for (final row in report.shifts)
        [
          row.shift.id,
          row.shift.staffName,
          row.shift.openedAt.toIso8601String(),
          row.shift.closedAt?.toIso8601String() ?? 'مفتوحة',
          row.totals.invoiceCount,
          CsvBuilder.number(row.totals.salesTotal),
          CsvBuilder.number(row.totals.expectedCash(row.shift.openingCash)),
          row.shift.countedCash == null
              ? ''
              : CsvBuilder.number(row.shift.countedCash!),
          row.shift.difference == null
              ? ''
              : CsvBuilder.number(row.shift.difference!),
        ],
      [],
      ['الموظف', 'فواتير', 'مبيعات'],
      for (final staff in report.staff)
        [
          staff.staffName,
          staff.invoiceCount,
          CsvBuilder.number(staff.salesTotal),
        ],
      [],
      ['الصنف', 'الكمية المبيعة', 'الإيراد'],
      for (final product in report.topProducts)
        [
          product.productName,
          product.soldQuantity,
          CsvBuilder.number(product.totalRevenue),
        ],
    ];

    final path = await const CsvSaver().save(
      fileName: CsvSaver.datedName(
        'end-of-day-${report.day.toIso8601String().substring(0, 10)}',
        DateTime.now(),
      ),
      content: CsvBuilder.table(['البند', 'القيمة'], rows),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          path == null
              ? 'csv.cancelled'.lang
              : 'csv.saved'.trArgs(args: [path]),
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
        title: Text('eod.title'.lang),
        actions: [
          BlocBuilder<EndOfDayCubit, EndOfDayState>(
            builder: (context, state) => IconButton(
              tooltip: 'csv.export'.lang,
              onPressed: state.report == null
                  ? null
                  : () => _export(state.report!),
              icon: const Icon(Icons.file_download_outlined),
            ),
          ),
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<EndOfDayCubit>().load(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: AppSpacing.s2),
        ],
      ),
      body: BlocBuilder<EndOfDayCubit, EndOfDayState>(
        builder: (context, state) {
          if (state.status == EndOfDayStatus.loading && state.report == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null) {
            return AppErrorState(
              message: state.error!.lang,
              onRetry: () => context.read<EndOfDayCubit>().load(),
            );
          }
          final report = state.report;
          if (report == null) return const SizedBox.shrink();

          final expectedTotal = report.shifts.fold<double>(
            0,
            (sum, row) => sum + row.totals.expectedCash(row.shift.openingCash),
          );
          final countedRows = report.shifts.where(
            (row) => row.shift.countedCash != null,
          );
          final countedTotal = countedRows.fold<double>(
            0,
            (sum, row) => sum + (row.shift.countedCash ?? 0),
          );
          final differenceTotal = countedRows.fold<double>(
            0,
            (sum, row) => sum + (row.shift.difference ?? 0),
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.s4),
                children: [
                  Row(
                    children: [
                      ChoiceChip(
                        label: Text('eod.today'.lang),
                        selected: _isSameDay(report.day, DateTime.now()),
                        onSelected: (_) =>
                            context.read<EndOfDayCubit>().load(DateTime.now()),
                      ),
                      const SizedBox(width: AppSpacing.s2),
                      ChoiceChip(
                        label: Text('eod.yesterday'.lang),
                        selected: _isSameDay(
                          report.day,
                          DateTime.now().subtract(const Duration(days: 1)),
                        ),
                        onSelected: (_) => context.read<EndOfDayCubit>().load(
                          DateTime.now().subtract(const Duration(days: 1)),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatArabicDate(report.day),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  _Section(
                    title: 'eod.sales_section'.lang,
                    children: [
                      _Stat(
                        'eod.net_sales'.lang,
                        report.netSales.money,
                        strong: true,
                      ),
                      _Stat(
                        'eod.invoices'.lang,
                        arabicNumber(report.invoiceCount),
                      ),
                      _Stat(
                        'eod.average_invoice'.lang,
                        report.averageInvoice.money,
                      ),
                      _Stat('eod.net_profit'.lang, report.netProfit.money),
                      _Stat('eod.tax'.lang, report.taxCollected.money),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  _Section(
                    title: 'eod.payments_section'.lang,
                    children: [
                      _Stat('shift.cash_sales'.lang, report.cashSales.money),
                      _Stat('shift.card_sales'.lang, report.cardSales.money),
                      _Stat(
                        'shift.down_payments'.lang,
                        report.downPayments.money,
                      ),
                      _Stat(
                        'shift.credit_sales'.lang,
                        report.creditSales.money,
                      ),
                      _Stat(
                        'shift.debt_collected'.lang,
                        report.debtCollected.money,
                      ),
                      _Stat(
                        'shift.cash_refunds'.lang,
                        report.cashRefunds.money,
                      ),
                      _Stat(
                        'eod.returns_total'.lang,
                        report.returnsTotal.money,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  _Section(
                    title: 'eod.purchases_section'.lang,
                    children: [
                      _Stat(
                        'eod.purchases_total'.lang,
                        report.purchasesTotal.money,
                      ),
                      _Stat(
                        'eod.supplier_payments'.lang,
                        report.supplierPayments.money,
                      ),
                      _Stat('eod.customer_debts'.lang, report.totalDebt.money),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  _Section(
                    title: 'eod.drawer_section'.lang,
                    children: [
                      _Stat('shift.expected_cash'.lang, expectedTotal.money),
                      _Stat('eod.counted_total'.lang, countedTotal.money),
                      _Stat(
                        'shift.difference'.lang,
                        differenceTotal.money,
                        alarm: differenceTotal != 0,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'eod.shifts_section'.lang,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  if (report.shifts.isEmpty)
                    SizedBox(
                      height: 160,
                      child: AppEmptyState(
                        icon: Icons.point_of_sale_outlined,
                        title: 'shift.no_history'.lang,
                      ),
                    )
                  else if (wide)
                    AppDataTable(
                      fillHeight: false,
                      columns: [
                        AppTableColumn(label: 'shift.staff'.lang, flex: 2),
                        AppTableColumn(label: 'shift.time'.lang, flex: 3),
                        AppTableColumn(
                          label: 'shift.invoices'.lang,
                          flex: 1,
                          align: TextAlign.center,
                        ),
                        AppTableColumn(
                          label: 'shift.sales_total'.lang,
                          flex: 2,
                          align: TextAlign.end,
                        ),
                        AppTableColumn(
                          label: 'shift.expected_cash'.lang,
                          flex: 2,
                          align: TextAlign.end,
                        ),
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
                        for (final row in report.shifts)
                          [
                            Text(row.shift.staffName),
                            Text(
                              '${formatArabicTime(row.shift.openedAt)}'
                              '${row.shift.closedAt == null ? '' : ' ← ${formatArabicTime(row.shift.closedAt!)}'}',
                            ),
                            Text(
                              arabicNumber(row.totals.invoiceCount),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              row.totals.salesTotal.money,
                              textAlign: TextAlign.end,
                            ),
                            Text(
                              row.totals
                                  .expectedCash(row.shift.openingCash)
                                  .money,
                              textAlign: TextAlign.end,
                            ),
                            Text(
                              row.shift.countedCash == null
                                  ? '—'
                                  : row.shift.countedCash!.money,
                              textAlign: TextAlign.end,
                            ),
                            Text(
                              row.shift.difference == null
                                  ? '—'
                                  : row.shift.difference!.money,
                              textAlign: TextAlign.end,
                            ),
                          ],
                      ],
                    )
                  else
                    Column(
                      children: [
                        for (final row in report.shifts)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(row.shift.staffName),
                            subtitle: Text(
                              '${formatArabicTime(row.shift.openedAt)} · '
                              '${arabicNumber(row.totals.invoiceCount)} فاتورة',
                            ),
                            trailing: Text(row.totals.salesTotal.money),
                          ),
                      ],
                    ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    'eod.staff_section'.lang,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  if (report.staff.isEmpty)
                    SizedBox(
                      height: 140,
                      child: AppEmptyState(
                        icon: Icons.people_outline,
                        title: 'audit.empty'.lang,
                      ),
                    )
                  else
                    AppDataTable(
                      fillHeight: false,
                      columns: [
                        AppTableColumn(label: 'shift.staff'.lang, flex: 3),
                        AppTableColumn(
                          label: 'shift.invoices'.lang,
                          flex: 2,
                          align: TextAlign.center,
                        ),
                        AppTableColumn(
                          label: 'shift.sales_total'.lang,
                          flex: 2,
                          align: TextAlign.end,
                        ),
                      ],
                      rows: [
                        for (final staff in report.staff)
                          [
                            Text(staff.staffName),
                            Text(
                              arabicNumber(staff.invoiceCount),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              staff.salesTotal.money,
                              textAlign: TextAlign.end,
                            ),
                          ],
                      ],
                    ),
                  const SizedBox(height: AppSpacing.s4),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _TopProducts(report: report)),
                        const SizedBox(width: AppSpacing.s4),
                        Expanded(child: _LowStock(report: report)),
                      ],
                    )
                  else ...[
                    _TopProducts(report: report),
                    const SizedBox(height: AppSpacing.s4),
                    _LowStock(report: report),
                  ],
                  const SizedBox(height: AppSpacing.s6),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          Wrap(
            spacing: AppSpacing.s4,
            runSpacing: AppSpacing.s3,
            children: children,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(
    this.label,
    this.value, {
    this.strong = false,
    this.alarm = false,
  });
  final String label;
  final String value;
  final bool strong;
  final bool alarm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 170,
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
              fontSize: strong ? 22 : 16,
              fontWeight: FontWeight.w800,
              color: alarm
                  ? theme.colorScheme.error
                  : (strong ? theme.colorScheme.primary : null),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopProducts extends StatelessWidget {
  const _TopProducts({required this.report});
  final EndOfDayReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'eod.top_products'.lang,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          if (report.topProducts.isEmpty)
            Text('common_empty'.lang, style: theme.textTheme.bodySmall),
          for (final product in report.topProducts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(product.productName)),
                  Text('×${arabicNumber(product.soldQuantity)}'),
                  const SizedBox(width: AppSpacing.s3),
                  Text(
                    product.totalRevenue.money,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LowStock extends StatelessWidget {
  const _LowStock({required this.report});
  final EndOfDayReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'eod.low_stock'.lang,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          if (report.lowStock.isEmpty)
            Text('eod.no_low_stock'.lang, style: theme.textTheme.bodySmall),
          for (final item in report.lowStock)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(item.productName)),
                  Text(
                    '${arabicNumber(item.quantity)} / ${arabicNumber(item.minQuantity)}',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
