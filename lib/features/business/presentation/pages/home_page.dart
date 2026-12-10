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

import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/licensing/presentation/widgets/trial_strip.dart';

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
        // على الديسكتوب العنوان مكتوب جوه الصفحة، فمفيش داعي نكرره فوق.
        title: AppBreakpoints.isDesktop(context)
            ? const SizedBox.shrink()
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
                    const TrialStrip(),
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
                      Text(
                        state.error!.lang,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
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
            horizontal: AppSpacing.s5,
            vertical: AppSpacing.s5,
          ),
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
            value.money,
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
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          child: Row(
            children: [
              AppIcon(
                AppIcons.warning,
                size: 18,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  'simple.low_stock_count'.trArgs(args: ['$count']),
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
        push: false,
      ),
      (
        label: 'simple.customers'.lang,
        icon: Icons.people_outline,
        route: AppRoutes.debts,
        push: false,
      ),
      (
        label: 'simple.invoices'.lang,
        icon: Icons.receipt_long_outlined,
        route: AppRoutes.sales,
        push: true,
      ),
      (
        label: 'purchases.title'.lang,
        icon: Icons.local_shipping_outlined,
        route: AppRoutes.purchases,
        push: true,
      ),
      (
        label: 'simple.movements'.lang,
        icon: Icons.swap_vert,
        route: AppRoutes.stockMovements,
        push: true,
      ),
      (
        label: 'simple.reports'.lang,
        icon: Icons.bar_chart_outlined,
        route: AppRoutes.reports,
        push: false,
      ),
      (
        label: 'simple.transfer'.lang,
        icon: Icons.qr_code_2,
        route: AppRoutes.transfer,
        push: true,
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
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
      },
    );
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
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s4,
          ),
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
              AppIcon(
                AppIcons.settings,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.s2),
              Text('simple.settings'.lang, style: theme.textTheme.bodyMedium),
              const SizedBox(width: AppSpacing.s1),
              // السهم جنب الكلام نفسه، مش على الطرف التاني من الشاشة.
              _ForwardChevron(
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// رئيسية الديسكتوب: لوحة واحدة فيها أرقام اليوم وآخر العمليات والنواقص،
/// والأدوات على جنب. مش كروت الموبايل ممدودة.
class _DesktopHome extends StatefulWidget {
  final BusinessData data;
  final BusinessState state;
  const _DesktopHome({required this.data, required this.state});
  @override
  State<_DesktopHome> createState() => _DesktopHomeState();
}

enum _InvoiceFilter { all, cash, credit, unpaid, returned }

class _DesktopHomeState extends State<_DesktopHome> {
  _InvoiceFilter filter = _InvoiceFilter.all;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// الفلتر + البحث: البحث بيلاقي برقم الفاتورة أو باسم العميل.
  bool _matches(SaleRecord sale) {
    final q = _query.trim();
    if (q.isNotEmpty &&
        !sale.number.contains(q) &&
        !(sale.customer ?? '').contains(q)) {
      return false;
    }
    return switch (filter) {
      _InvoiceFilter.all => true,
      _InvoiceFilter.cash => sale.paymentMethod == 'cash',
      _InvoiceFilter.credit => sale.paymentMethod != 'cash',
      _InvoiceFilter.unpaid => sale.remaining > 0,
      _InvoiceFilter.returned => sale.hasReturn,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final data = widget.data;
    final state = widget.state;
    final lowStockProducts =
        data.products.where((p) => p.isLowStock).toList(growable: false);
    final outOfStock = data.products.where((p) => p.stockQuantity <= 0).length;
    final debtors = data.customers.where((c) => c.totalDebt > 0).length;
    final shown = data.sales.where(_matches).take(8).toList(growable: false);
    final shownTotal = shown.fold<double>(0, (sum, sale) => sum + sale.total);

    // الأكثر مبيعًا من سطور فواتير اليوم نفسها، مش رقم محسوب بره التطبيق.
    final sold = <String, ({int qty, double revenue})>{};
    for (final sale in data.sales) {
      for (final line in sale.lines) {
        final prev = sold[line.name] ?? (qty: 0, revenue: 0.0);
        sold[line.name] = (
          qty: prev.qty + line.quantity,
          revenue: prev.revenue + line.quantity * line.price,
        );
      }
    }
    final topSellers = sold.entries.toList()
      ..sort((a, b) => b.value.qty.compareTo(a.value.qty));

    final money = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: [ui.FontFeature.tabularFigures()],
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1320),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s4),
          children: [
            const TrialStrip(),
            // شريط علوي واحد: العنوان والتاريخ، البحث، وبيع جديد.
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('لوحة التحكم', style: theme.textTheme.displaySmall),
                    const SizedBox(height: 2),
                    Text(
                      formatArabicDate(DateTime.now()),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'ابحث عن منتج أو فاتورة...',
                      hintStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: scheme.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: scheme.primary),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                FilledButton.icon(
                  onPressed: () => context.go(AppRoutes.pos),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('بيع جديد'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AppStatTile(
                      label: 'مبيعات اليوم',
                      value: data.todaySales.money,
                      icon: Icons.trending_up,
                      secondary:
                          '${arabicNumber(data.todayInvoices)} فاتورة النهاردة',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: AppStatTile(
                      label: 'مستحقات العملاء',
                      value: data.totalDebt.money,
                      icon: Icons.account_balance_wallet_outlined,
                      tone: AppStatTone.debt,
                      secondary: '${arabicNumber(debtors)} عميل عليهم ديون',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: AppStatTile(
                      label: 'عدد المنتجات',
                      value: arabicNumber(data.products.length),
                      icon: Icons.inventory_2_outlined,
                      tone: AppStatTone.normal,
                      compactValue: true,
                      secondary:
                          '${arabicNumber(lowStockProducts.length)} صنف قارب على النفاد',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: AppStatTile(
                      label: 'أصناف منخفضة المخزون',
                      value: arabicNumber(lowStockProducts.length),
                      icon: Icons.warning_amber_rounded,
                      tone: AppStatTone.warning,
                      compactValue: true,
                      alarm: lowStockProducts.isNotEmpty,
                      secondary: outOfStock == 0
                          ? 'مفيش صنف نفد بالكامل'
                          : '${arabicNumber(outOfStock)} صنف نفد بالكامل',
                      secondaryIsAlarm: outOfStock > 0,
                    ),
                  ),
                ],
              ),
            ),
            if (!state.loading && data.products.isEmpty) ...[
              const SizedBox(height: AppSpacing.s3),
              _FirstProductCard(
                onTap: () => context.push(AppRoutes.addProduct),
              ),
            ],
            const SizedBox(height: AppSpacing.s4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _invoicesCard(context, shown, shownTotal, money),
                ),
                const SizedBox(width: AppSpacing.s4),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _lowStockCard(context, lowStockProducts),
                      const SizedBox(height: AppSpacing.s4),
                      _topSellersCard(context, topSellers, money),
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

  /// كارت أبيض بحد رفيع، من غير ظل.
  Widget _card(BuildContext context, List<Widget> children) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _invoicesCard(
    BuildContext context,
    List<SaleRecord> shown,
    double shownTotal,
    TextStyle? money,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _card(context, [
      Row(
        children: [
          Text('أحدث الفواتير', style: theme.textTheme.headlineLarge),
          const SizedBox(width: AppSpacing.s2),
          Text(
            'simple.invoices_today'.trArgs(
              args: [arabicNumber(widget.data.todayInvoices)],
            ),
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.s3),
      Row(
        children: [
          for (final (value, label) in [
            (_InvoiceFilter.all, 'الكل'),
            (_InvoiceFilter.cash, 'نقدي'),
            (_InvoiceFilter.credit, 'آجل'),
            (_InvoiceFilter.returned, 'مرتجع'),
            (_InvoiceFilter.unpaid, 'غير مسددة'),
          ])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.s2),
              child: _FilterChip(
                label: label,
                selected: filter == value,
                onTap: () => setState(() => filter = value),
              ),
            ),
          const Spacer(),
          Text(
            'عرض ${arabicNumber(shown.length)} فواتير',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.s2),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
          child: Text(
            'simple.no_invoices'.lang,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        )
      else
        AppDataTable(
          fillHeight: false,
          dense: true,
          onRowTap: (_) => context.push(AppRoutes.sales),
          columns: const [
            AppTableColumn(label: 'رقم الفاتورة', flex: 6),
            AppTableColumn(label: 'العميل', flex: 6),
            AppTableColumn(label: 'الأصناف', flex: 4, align: TextAlign.center),
            AppTableColumn(label: 'طريقة الدفع', flex: 6),
            AppTableColumn(label: 'الإجمالي', flex: 4, align: TextAlign.end),
            AppTableColumn(label: 'الحالة', flex: 6),
            AppTableColumn(label: 'الوقت', flex: 4),
          ],
          rows: [
            for (final sale in shown)
              [
                Text(
                  '\u2066${sale.number}\u2069',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: money?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  sale.customer ?? 'بدون اسم',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(arabicNumber(sale.lines.length), style: money),
                Text(sale.paymentMethod == 'cash' ? 'نقدي' : 'آجل'),
                Text(
                  sale.total.money,
                  maxLines: 1,
                  style: money?.copyWith(fontWeight: FontWeight.w600),
                ),
                // الحالة بلون: أحمر للمرتجع، برتقالي لسه عليها فلوس،
                // وأخضر للمكتملة.
                Text(
                  sale.fullyReturned
                      ? 'مرتجعة'
                      : sale.hasReturn
                          ? 'مرتجعة جزئياً'
                          : sale.remaining > 0
                              ? 'غير مسددة'
                              : 'مكتملة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: money?.copyWith(
                    color: sale.hasReturn
                        ? scheme.error
                        : sale.remaining > 0
                            ? scheme.tertiary
                            : scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  formatArabicTime(sale.date),
                  maxLines: 1,
                  style: money?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
          ],
        ),
      const SizedBox(height: AppSpacing.s2),
      Row(
        children: [
          Text(
            'simple.shown_total'.trArgs(args: [shownTotal.money]),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),
          Text(
            'عرض أحدث ${arabicNumber(shown.length)} فواتير من سجل اليوم',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ]);
  }

  Widget _lowStockCard(BuildContext context, List<ProductEntity> products) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _card(context, [
      Row(
        children: [
          Text('تنبيهات المخزون', style: theme.textTheme.headlineLarge),
          const SizedBox(width: AppSpacing.s2),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s2,
              vertical: 1,
            ),
            decoration: BoxDecoration(
              color: scheme.tertiary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              arabicNumber(products.length),
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.tertiary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
      const SizedBox(height: 2),
      Text(
        // العربي بيفرّق بين الواحد والجمع.
        products.length == 1
            ? 'صنف واحد يحتاج توريد'
            : '${arabicNumber(products.length)} أصناف تحتاج توريد',
        style: theme.textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: AppSpacing.s2),
      if (products.isEmpty)
        Text(
          'كل المنتجات كمياتها كويسة.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        )
      else
        for (final product in products.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        // متبقي كام من حد التنبيه المسجّل للصنف.
                        'متبقي ${arabicNumber(product.stockQuantity)} من '
                        '${arabicNumber(product.minStockLimit)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.tertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.inventory),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.primary,
                    side: BorderSide(color: scheme.primary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s3,
                      vertical: AppSpacing.s1,
                    ),
                    minimumSize: const Size(0, 30),
                    textStyle: theme.textTheme.labelMedium,
                  ),
                  child: const Text('اطلب'),
                ),
              ],
            ),
          ),
    ]);
  }

  Widget _topSellersCard(
    BuildContext context,
    List<MapEntry<String, ({int qty, double revenue})>> sellers,
    TextStyle? money,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _card(context, [
      Text('الأكثر مبيعاً اليوم', style: theme.textTheme.headlineLarge),
      const SizedBox(height: AppSpacing.s2),
      if (sellers.isEmpty)
        Text(
          'لسه مفيش مبيعات النهاردة.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        )
      else
        for (final (index, entry) in sellers.take(4).indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
            child: Row(
              children: [
                // شارة الترتيب.
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    arabicNumber(index + 1),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${arabicNumber(entry.value.qty)} عبوة',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  entry.value.revenue.money,
                  style: money?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
    ]);
  }
}

/// شيبس فلتر الفواتير: المختار تعبئة خضراء فاتحة زي المرجع.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.primary.withValues(alpha: 0.10) : scheme.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.45)
                  : scheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected ? scheme.primary : scheme.onSurface,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
