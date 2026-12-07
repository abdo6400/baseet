import 'package:baseet/core/common/breakpoints.dart';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/app_stat_tile.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/business_data.dart';
import '../cubits/business_cubit.dart';

/// الرئيسية: مهمة واحدة واضحة (بيع جديد)، بعدها أرقام اليوم، وبعدها بقية الأدوات.
/// الترتيب مقصود: الكاشير بيدخل يعمل بيعة، مش يتفرج على شبكة أيقونات متساوية.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // شاشة جذر: مفيش سهم رجوع.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        // على الشاشات الواسعة اسم التطبيق موجود في السايدبار، فمش بنكرره فوق.
        title: AppBreakpoints.isDesktop(context)
            ? Text('simple.home'.lang)
            : Text('app_name'.lang),
        actions: [
          const NotificationsBell(),
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<BusinessCubit>().load(),
            icon: AppIcon(AppIcons.refresh),
          ),
        ],
      ),
      body: BlocBuilder<BusinessCubit, BusinessState>(
        builder: (context, state) {
          final data = state.data;
          final theme = Theme.of(context);
          final hasProducts = data.products.isNotEmpty;
          if (AppBreakpoints.isDesktop(context)) {
            return _DesktopHome(data: data, state: state);
          }
          return RefreshIndicator(
            onRefresh: () => context.read<BusinessCubit>().load(),
            // على الشاشات الكبيرة المحتوى بيفضل في عمود مقروء بدل ما يتمدد.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s4,
                    AppSpacing.s2,
                    AppSpacing.s4,
                    120,
                  ),
                  children: [
                    _StoreHeader(storeName: data.storeName),
                    const SizedBox(height: AppSpacing.s4),
                    _PrimaryAction(
                      title: 'simple.sell'.lang,
                      subtitle: 'simple.sell_hint'.lang,
                      onTap: () => context.go(AppRoutes.pos),
                    ),
                    if (state.loading) ...[
                      const SizedBox(height: AppSpacing.s3),
                      const LinearProgressIndicator(),
                    ],
                    if (state.error != null) ...[
                      const SizedBox(height: AppSpacing.s3),
                      Text(state.error!.lang,
                          style: TextStyle(color: theme.colorScheme.error)),
                    ],
                    const SizedBox(height: AppSpacing.s3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'simple.today_sales'.lang,
                            value: data.todaySales,
                            icon: Icons.trending_up,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s3),
                        Expanded(
                          child: _StatTile(
                            label: 'simple.customer_debt'.lang,
                            value: data.totalDebt,
                            icon: Icons.account_balance_wallet_outlined,
                            tone: _StatTone.debt,
                          ),
                        ),
                      ],
                    ),
                    if (data.products
                        .where((p) => p.isLowStock)
                        .isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s3),
                      _LowStockBanner(
                        count: data.lowStock,
                        onTap: () => context.go(AppRoutes.inventory),
                      ),
                    ],
                    if (!state.loading && !hasProducts) ...[
                      const SizedBox(height: AppSpacing.s3),
                      _FirstProductCard(
                        onTap: () => context.push(AppRoutes.addProduct),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s6),
                    Text(
                      'simple.tools_section'.lang,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    _ToolsGrid(hasProducts: hasProducts),
                    const SizedBox(height: AppSpacing.s5),
                    _SettingsRow(onTap: () => context.go(AppRoutes.more)),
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

/// سهم "افتح" مرسوم بإيدينا عشان يتبع اتجاه اللغة بالظبط:
/// في العربي بيشاور شمال، وفي الإنجليزي يمين (أيقونات Material بتتقلب لوحدها).
class _ForwardChevron extends StatelessWidget {
  final Color? color;
  final double size;
  const _ForwardChevron({this.color, this.size = 18});

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final resolved = color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ChevronPainter(color: resolved, pointsLeft: isRtl),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  final Color color;
  final bool pointsLeft;
  const _ChevronPainter({required this.color, required this.pointsLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    final path = Path();
    final tip = pointsLeft ? w * 0.34 : w * 0.66;
    final back = pointsLeft ? w * 0.66 : w * 0.34;
    path.moveTo(back, h * 0.24);
    path.lineTo(tip, h * 0.5);
    path.lineTo(back, h * 0.76);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ChevronPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.pointsLeft != pointsLeft;
}

class _StoreHeader extends StatelessWidget {
  final String storeName;
  const _StoreHeader({required this.storeName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // اسم المحل لو المستخدم كتبه؛ لو مش مكتوب منكررش اسم التطبيق اللي فوق.
        if (storeName.isNotEmpty) ...[
          Text(
            storeName,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.s1),
        ],
        Text(
          'simple.home_hint'.lang,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// الإجراء الأساسي: بيشة واحدة كبيرة بلون العلامة، مش كارت زي الباقي.
class _PrimaryAction extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _PrimaryAction({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onPrimary = theme.colorScheme.onPrimary;
    return Material(
      color: theme.colorScheme.primary,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s5, vertical: AppSpacing.s5),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: onPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: AppIcon(AppIcons.cart, color: onPrimary, size: 24),
              ),
              const SizedBox(width: AppSpacing.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onPrimary.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              _ForwardChevron(color: onPrimary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

enum _StatTone { sales, debt }

class _StatTile extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final _StatTone tone;
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.tone = _StatTone.sales,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueColor = tone == _StatTone.debt
        ? theme.colorScheme.secondary
        : theme.colorScheme.primary;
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
          Row(
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.s1),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            '${value.toStringAsFixed(2)} ${'pos_currency'.lang}',
            // أرقام بعرض ثابت عشان المقارنة بالعين تبقى سهلة.
            style: theme.textTheme.titleLarge?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _LowStockBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _LowStockBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.tertiary.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
          child: Row(
            children: [
              AppIcon(AppIcons.warning,
                  size: 18, color: theme.colorScheme.tertiary),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  '${'simple.low_stock'.lang}: $count',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const _ForwardChevron(size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _FirstProductCard extends StatelessWidget {
  final VoidCallback onTap;
  const _FirstProductCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.primary, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Row(
            children: [
              AppIcon(AppIcons.add, color: theme.colorScheme.primary, size: 24),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'simple.first_product'.lang,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'simple.first_product_hint'.lang,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolsGrid extends StatelessWidget {
  final bool hasProducts;
  const _ToolsGrid({required this.hasProducts});

  @override
  Widget build(BuildContext context) {
    final items = <({String label, IconData icon, String route, bool push})>[
      (
        label: 'simple.products'.lang,
        icon: Icons.inventory_2_outlined,
        route: AppRoutes.inventory,
        push: false
      ),
      (
        label: 'simple.customers'.lang,
        icon: Icons.people_outline,
        route: AppRoutes.debts,
        push: false
      ),
      (
        label: 'simple.invoices'.lang,
        icon: Icons.receipt_long_outlined,
        route: AppRoutes.sales,
        push: true
      ),
      (
        label: 'purchases.title'.lang,
        icon: Icons.local_shipping_outlined,
        route: AppRoutes.purchases,
        push: true
      ),
      (
        label: 'simple.movements'.lang,
        icon: Icons.swap_vert,
        route: AppRoutes.stockMovements,
        push: true
      ),
      (
        label: 'simple.reports'.lang,
        icon: Icons.bar_chart_outlined,
        route: AppRoutes.reports,
        push: false
      ),
      (
        label: 'simple.transfer'.lang,
        icon: Icons.qr_code_2,
        route: AppRoutes.transfer,
        push: true
      ),
    ];
    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth > 800 ? 3 : 2;
      final width = (box.maxWidth - AppSpacing.s3 * (columns - 1)) / columns;
      return Wrap(
        spacing: AppSpacing.s3,
        runSpacing: AppSpacing.s3,
        children: [
          for (final item in items)
            SizedBox(
              width: width,
              child: _ToolTile(
                label: item.label,
                icon: item.icon,
                onTap: () => item.push
                    ? context.push(item.route)
                    : context.go(item.route),
              ),
            ),
        ],
      );
    });
  }
}

class _ToolTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _ToolTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s4, vertical: AppSpacing.s4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final VoidCallback onTap;
  const _SettingsRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
          child: Row(
            children: [
              AppIcon(AppIcons.settings,
                  size: 20, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.s2),
              Text('simple.settings'.lang, style: theme.textTheme.bodyMedium),
              const SizedBox(width: AppSpacing.s1),
              // السهم جنب الكلام نفسه، مش على الطرف التاني من الشاشة.
              _ForwardChevron(
                  size: 16, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// رئيسية الديسكتوب: لوحة واحدة فيها أرقام اليوم وآخر العمليات والنواقص،
/// والأدوات على جنب. مش كروت الموبايل ممدودة.
class _DesktopHome extends StatelessWidget {
  final BusinessData data;
  final BusinessState state;
  const _DesktopHome({required this.data, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lowStockProducts =
        data.products.where((p) => p.isLowStock).toList(growable: false);
    final recentSales = data.sales.take(6).toList(growable: false);
    final money = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: [ui.FontFeature.tabularFigures()],
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s3,
            AppSpacing.s4,
            AppSpacing.s4,
          ),
          children: [
            Row(
              children: [
                Expanded(child: _StoreHeader(storeName: data.storeName)),
                FilledButton.icon(
                  onPressed: () => context.go(AppRoutes.pos),
                  icon: AppIcon(AppIcons.cart, size: 18),
                  label: Text('simple.sell'.lang),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppStatTile(
                    label: 'simple.today_sales'.lang,
                    value:
                        '${data.todaySales.toStringAsFixed(2)} ${'pos_currency'.lang}',
                    icon: Icons.trending_up,
                  ),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: AppStatTile(
                    label: 'simple.customer_debt'.lang,
                    value:
                        '${data.totalDebt.toStringAsFixed(2)} ${'pos_currency'.lang}',
                    icon: Icons.account_balance_wallet_outlined,
                    tone: AppStatTone.debt,
                  ),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: AppStatTile(
                    label: 'عدد المنتجات',
                    value: '${data.products.length}',
                    icon: Icons.inventory_2_outlined,
                    tone: AppStatTone.normal,
                  ),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: AppStatTile(
                    label: 'simple.low_stock'.lang,
                    value: '${lowStockProducts.length}',
                    icon: Icons.warning_amber_rounded,
                    tone: lowStockProducts.isEmpty
                        ? AppStatTone.normal
                        : AppStatTone.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('آخر العمليات', style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.s2),
                      SizedBox(
                        height: 300,
                        child: recentSales.isEmpty
                            ? Text('simple.no_invoices'.lang)
                            : AppDataTable(
                                onRowTap: (_) => context.push(AppRoutes.sales),
                                columns: const [
                                  AppTableColumn(label: 'الفاتورة', flex: 3),
                                  AppTableColumn(label: 'العميل', flex: 4),
                                  AppTableColumn(
                                    label: 'الإجمالي',
                                    flex: 2,
                                    align: TextAlign.end,
                                  ),
                                  AppTableColumn(
                                    label: 'المتبقي',
                                    flex: 2,
                                    align: TextAlign.end,
                                  ),
                                ],
                                rows: [
                                  for (final sale in recentSales)
                                    [
                                      Text(
                                        sale.number,
                                        maxLines: 1,
                                        style: money?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        sale.customer ??
                                            'simple.cash_customer'.lang,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        sale.total.toStringAsFixed(2),
                                        maxLines: 1,
                                        style: money,
                                      ),
                                      Text(
                                        sale.remaining.toStringAsFixed(2),
                                        maxLines: 1,
                                        style: money?.copyWith(
                                          color: sale.remaining > 0
                                              ? theme.colorScheme.secondary
                                              : theme
                                                  .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                ],
                              ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text('simple.low_stock'.lang,
                          style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.s2),
                      if (lowStockProducts.isEmpty)
                        Text(
                          'كل المنتجات كمياتها كويسة.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        for (final product in lowStockProducts)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.s1,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: theme.colorScheme.tertiary,
                                ),
                                const SizedBox(width: AppSpacing.s1),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          product.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.s2),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.tertiary
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'المتبقي ${product.stockQuantity}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme.colorScheme.tertiary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s4),
                SizedBox(
                  width: 300,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('simple.tools_section'.lang,
                          style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'simple.products'.lang,
                        icon: Icons.inventory_2_outlined,
                        onTap: () => context.go(AppRoutes.inventory),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'simple.customers'.lang,
                        icon: Icons.people_outline,
                        onTap: () => context.go(AppRoutes.debts),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'simple.invoices'.lang,
                        icon: Icons.receipt_long_outlined,
                        onTap: () => context.push(AppRoutes.sales),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'purchases.title'.lang,
                        icon: Icons.local_shipping_outlined,
                        onTap: () => context.push(AppRoutes.purchases),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'simple.movements'.lang,
                        icon: Icons.swap_vert,
                        onTap: () => context.push(AppRoutes.stockMovements),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'simple.reports'.lang,
                        icon: Icons.bar_chart_outlined,
                        onTap: () => context.go(AppRoutes.reports),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _ToolTile(
                        label: 'simple.transfer'.lang,
                        icon: Icons.qr_code_2,
                        onTap: () => context.push(AppRoutes.transfer),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      _SettingsRow(onTap: () => context.go(AppRoutes.more)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
