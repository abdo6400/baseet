import 'dart:ui' show FontFeature;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/common/widgets/kit/app_card.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';
import 'package:baseet/core/theme/tokens/app_semantic_colors.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/business/domain/entities/business_data.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';
import 'package:baseet/features/licensing/presentation/widgets/trial_strip.dart';

/// الرئيسية: نظرة واحدة على المحل النهاردة.
/// الديسكتوب: أرقام فوق، وآخر الفواتير جنب التنبيهات.
/// الموبايل: كارت المبيعات الكبير، وزرار البيع، وبعده التنبيهات.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = AppBreakpoints.isDesktop(context);
    return BlocBuilder<BusinessCubit, BusinessState>(
      builder: (context, state) {
        final data = state.data;
        return RefreshIndicator(
          onRefresh: () => context.read<BusinessCubit>().load(),
          child: wide
              ? _DesktopHome(data: data, state: state)
              : _MobileHome(data: data, state: state),
        );
      },
    );
  }
}

// ————————————————————————— الديسكتوب —————————————————————————

class _DesktopHome extends StatelessWidget {
  const _DesktopHome({required this.data, required this.state});

  final BusinessData data;
  final BusinessState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lowStock =
        data.products.where((p) => p.isLowStock).toList(growable: false);
    final debtors = data.customers.where((c) => c.totalDebt > 0).length;
    final average =
        data.todayInvoices == 0 ? 0.0 : data.todaySales / data.todayInvoices;
    final recent = [...data.sales]..sort((a, b) => b.date.compareTo(a.date));
    final topSellers = _topSellers(data);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s6,
        AppSpacing.s5,
        AppSpacing.s6,
        AppSpacing.s10,
      ),
      children: [
        const TrialStrip(),
        Row(
          children: [
            Expanded(
              child: StatBlock(
                label: 'مبيعات اليوم',
                value: MoneyText(
                  data.todaySales,
                  size: 28,
                  color: AppSemanticColors.of(context).accent,
                ),
                hint: '${arabicNumber(data.todayInvoices)} فاتورة النهاردة',
                icon: AppIcons.trendingUp,
                tone: StatTone.accent,
              ),
            ),
            const SizedBox(width: AppSpacing.s4),
            Expanded(
              child: StatBlock(
                label: 'مستحقات العملاء',
                value: MoneyText(data.totalDebt, size: 26),
                hint: '${arabicNumber(debtors)} عميل عليهم ديون',
                icon: AppIcons.wallet,
                tone: StatTone.danger,
              ),
            ),
            const SizedBox(width: AppSpacing.s4),
            Expanded(
              child: StatBlock(
                label: 'متوسط الفاتورة',
                value: MoneyText(average, size: 26),
                hint: 'من ${arabicNumber(data.todayInvoices)} فاتورة',
                icon: AppIcons.receipt,
              ),
            ),
            const SizedBox(width: AppSpacing.s4),
            Expanded(
              child: StatBlock(
                label: 'أصناف قاربت على النفاد',
                value: Text(
                  arabicNumber(lowStock.length),
                  style: TextStyle(
                    fontFamily: AppTypographyTokens.displayFontFamily,
                    fontSize: 26,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: lowStock.isEmpty
                        ? scheme.onSurface
                        : AppSemanticColors.of(context).warning,
                  ),
                ),
                hint: 'من ${arabicNumber(data.products.length)} صنف',
                icon: AppIcons.warning,
                tone: lowStock.isEmpty ? StatTone.normal : StatTone.warning,
                onTap: () => context.go(AppRoutes.inventory),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        SizedBox(
          height: 392,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: AppCard(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s5,
                    AppSpacing.s4,
                    AppSpacing.s5,
                    AppSpacing.s3,
                  ),
                  child: Column(
                    children: [
                      SectionHeader(
                        title: 'آخر الفواتير',
                        subtitle: 'أحدث العمليات على الجهاز',
                        trailing: TextButton(
                          onPressed: () => context.go(AppRoutes.sales),
                          child: const Text('كل الفواتير'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s3),
                      Expanded(
                        child: recent.isEmpty
                            ? const _EmptyHint(
                                icon: AppIcons.receipt,
                                text: 'لسه مفيش فواتير النهاردة',
                              )
                            : _InvoicesTable(sales: recent.take(6).toList()),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s4),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    SizedBox(
                      height: 200,
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.s4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'محتاج انتباهك'),
                            const SizedBox(height: AppSpacing.s2),
                            _AlertRow(
                              icon: AppIcons.warning,
                              color: AppSemanticColors.of(context).warning,
                              text: lowStock.isEmpty
                                  ? 'المخزون كله تمام'
                                  : '${arabicNumber(lowStock.length)} صنف قارب على النفاد',
                              onTap: () => context.go(AppRoutes.inventory),
                            ),
                            _AlertRow(
                              icon: AppIcons.wallet,
                              color: AppSemanticColors.of(context).debt,
                              text: debtors == 0
                                  ? 'مفيش ديون على العملاء'
                                  : '${arabicNumber(debtors)} عميل عليهم ديون',
                              onTap: () => context.go(AppRoutes.debts),
                            ),
                            _AlertRow(
                              icon: AppIcons.checkCircle,
                              color: AppSemanticColors.of(context).success,
                              text: data.todayInvoices == 0
                                  ? 'ابدأ أول فاتورة النهاردة'
                                  : 'النهاردة تمام — ${arabicNumber(data.todayInvoices)} فاتورة',
                              onTap: () => context.go(AppRoutes.pos),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.s4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'الأكثر بيعًا'),
                            const SizedBox(height: AppSpacing.s2),
                            Expanded(
                              child: topSellers.isEmpty
                                  ? const _EmptyHint(
                                      icon: AppIcons.tag,
                                      text: 'البيع بيبدأ من الكاشير',
                                    )
                                  : Column(
                                      children: [
                                        for (final item in topSellers.take(3))
                                          _TopSellerRow(
                                            name: item.name,
                                            qty: item.qty,
                                            share: item.share,
                                          ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!state.loading && data.products.isEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          AppCard(
            child: Row(
              children: [
                AppIcon(AppIcons.products, size: 28),
                const SizedBox(width: AppSpacing.s3),
                const Expanded(
                  child: Text('ابدأ بإضافة أول صنف عشان تقدر تبيع'),
                ),
                FilledButton(
                  onPressed: () => context.push(AppRoutes.addProduct),
                  child: const Text('إضافة صنف'),
                ),
              ],
            ),
          ),
        ],
        if (state.loading) ...[
          const SizedBox(height: AppSpacing.s4),
          const LinearProgressIndicator(minHeight: 2),
        ],
        if (state.error != null) ...[
          const SizedBox(height: AppSpacing.s3),
          Text(
            state.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}

class _InvoicesTable extends StatelessWidget {
  const _InvoicesTable({required this.sales});

  final List<SaleRecord> sales;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final head = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );

    Widget cell(String text,
            {int flex = 2, TextAlign align = TextAlign.start}) =>
        Expanded(
          flex: flex,
          child: Text(
            text,
            textAlign: align,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s2),
          child: Row(
            children: [
              Expanded(flex: 2, child: Text('الفاتورة', style: head)),
              Expanded(flex: 3, child: Text('العميل', style: head)),
              Expanded(flex: 2, child: Text('النوع', style: head)),
              Expanded(
                flex: 3,
                child: Text('الإجمالي', style: head, textAlign: TextAlign.end),
              ),
              Expanded(
                flex: 2,
                child: Text('الحالة', style: head, textAlign: TextAlign.end),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sales.length,
            separatorBuilder: (_, __) => HairLine(),
            itemBuilder: (context, i) {
              final sale = sales[i];
              final paid = sale.remaining <= 0.005;
              return SizedBox(
                height: 44,
                child: Row(
                  children: [
                    cell(sale.number, flex: 2),
                    cell(
                        sale.customer?.trim().isNotEmpty == true
                            ? sale.customer!
                            : 'عميل نقدي',
                        flex: 3),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: StatusChip(
                          label: paid ? 'نقدي' : 'آجل',
                          tone: paid ? ChipTone.neutral : ChipTone.warning,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        sale.total.money,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          formatArabicTime(sale.date),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.icon,
    required this.color,
    required this.text,
    this.onTap,
  });

  final dynamic icon;
  final Color color;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: AppIcon(icon, size: 16, color: color),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            AppIcon(
              AppIcons.chevronLeft,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopSellerRow extends StatelessWidget {
  const _TopSellerRow({
    required this.name,
    required this.qty,
    required this.share,
  });

  final String name;
  final int qty;
  final double share;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Text(
                arabicNumber(qty),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: share.clamp(0.04, 1.0),
              minHeight: 4,
              backgroundColor: scheme.surfaceContainer,
              valueColor: AlwaysStoppedAnimation(scheme.tertiary),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.text});

  final dynamic icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 26, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.s2),
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

// ————————————————————————— الموبايل —————————————————————————

class _MobileHome extends StatelessWidget {
  const _MobileHome({required this.data, required this.state});

  final BusinessData data;
  final BusinessState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lowStock =
        data.products.where((p) => p.isLowStock).toList(growable: false);
    final debtors = data.customers.where((c) => c.totalDebt > 0).length;
    final recent = [...data.sales]..sort((a, b) => b.date.compareTo(a.date));

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s4,
        AppSpacing.s3,
        AppSpacing.s4,
        AppSpacing.s10,
      ),
      children: [
        const TrialStrip(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.storeName.trim().isEmpty ? 'محلك' : data.storeName,
                    style: theme.textTheme.headlineMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formatArabicDate(DateTime.now()),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s4),
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مبيعات اليوم',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onPrimary.withValues(alpha: 0.66),
                ),
              ),
              const SizedBox(height: 2),
              MoneyText(
                data.todaySales,
                size: 32,
                color: scheme.onPrimary,
                currencyColor: scheme.onPrimary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppSpacing.s3),
              Container(
                  height: 1, color: scheme.onPrimary.withValues(alpha: 0.12)),
              const SizedBox(height: AppSpacing.s3),
              Row(
                children: [
                  _HeroStat(
                    label: 'فواتير',
                    value: arabicNumber(data.todayInvoices),
                  ),
                  _HeroStat(
                    label: 'ديون',
                    value: data.totalDebt.money,
                  ),
                  _HeroStat(
                    label: 'نواقص',
                    value: arabicNumber(lowStock.length),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.tertiary,
                  foregroundColor: scheme.onPrimary,
                  minimumSize: const Size(0, 50),
                ),
                onPressed: () => context.go(AppRoutes.pos),
                icon: const AppIcon(AppIcons.pos, size: 19),
                label: const Text('فاتورة جديدة'),
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                ),
                onPressed: () => context.go(AppRoutes.debts),
                icon: const AppIcon(AppIcons.wallet, size: 18),
                label: const Text('تحصيل'),
              ),
            ),
          ],
        ),
        if (state.loading) ...[
          const SizedBox(height: AppSpacing.s3),
          const LinearProgressIndicator(minHeight: 2),
        ],
        if (state.error != null) ...[
          const SizedBox(height: AppSpacing.s3),
          Text(
            state.error!,
            style: TextStyle(color: scheme.error),
          ),
        ],
        const SizedBox(height: AppSpacing.s4),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'محتاج انتباهك'),
              const SizedBox(height: AppSpacing.s1),
              _AlertRow(
                icon: AppIcons.warning,
                color: AppSemanticColors.of(context).warning,
                text: lowStock.isEmpty
                    ? 'المخزون كله تمام'
                    : '${arabicNumber(lowStock.length)} صنف قارب على النفاد',
                onTap: () => context.go(AppRoutes.inventory),
              ),
              _AlertRow(
                icon: AppIcons.wallet,
                color: AppSemanticColors.of(context).debt,
                text: debtors == 0
                    ? 'مفيش ديون على العملاء'
                    : '${arabicNumber(debtors)} عميل عليهم ديون',
                onTap: () => context.go(AppRoutes.debts),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'آخر الفواتير',
                trailing: TextButton(
                  onPressed: () => context.go(AppRoutes.sales),
                  child: const Text('الكل'),
                ),
              ),
              const SizedBox(height: AppSpacing.s1),
              if (recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  child: _EmptyHint(
                    icon: AppIcons.receipt,
                    text: 'لسه مفيش فواتير النهاردة',
                  ),
                )
              else
                for (final sale in recent.take(4))
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sale.customer?.trim().isNotEmpty == true
                                    ? sale.customer!
                                    : 'عميل نقدي',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                              Text(
                                '${sale.number} · ${formatArabicTime(sale.date)}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s2),
                        Text(
                          sale.total.money,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ————————————————————————— بيانات مشتركة —————————————————————————

class _Seller {
  const _Seller(this.name, this.qty, this.share);
  final String name;
  final int qty;
  final double share;
}

List<_Seller> _topSellers(BusinessData data) {
  final sold = <String, int>{};
  for (final sale in data.sales) {
    for (final line in sale.lines) {
      sold[line.name] = (sold[line.name] ?? 0) + line.quantity;
    }
  }
  if (sold.isEmpty) return const [];
  final entries = sold.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final max = entries.first.value.toDouble();
  return [
    for (final entry in entries)
      _Seller(entry.key, entry.value, max == 0 ? 0 : entry.value / max),
  ];
}
