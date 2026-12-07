import 'package:baseet/core/common/breakpoints.dart';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import '../cubits/business_cubit.dart';
import 'product_editor_page.dart';
import 'package:baseet/core/utils/money.dart';

/// المخزون: بحث وفلتر من الهيدر، وبعدها إما جدول كثيف على الديسكتوب
/// أو كروت على الموبايل. الاتنين بيقروا نفس البيانات.
class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  String query = '';
  bool lowOnly = false;

  @override
  Widget build(BuildContext context) {
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('simple.products'.lang),
        actions: [
          IconButton(
            tooltip: 'stock.title'.lang,
            onPressed: () => context.push(AppRoutes.stockMovements),
            icon: const Icon(Icons.swap_vert),
          ),
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<BusinessCubit>().load(),
            icon: AppIcon(AppIcons.refresh),
          ),
        ],
      ),
      body: BlocBuilder<BusinessCubit, BusinessState>(
        builder: (context, state) {
          final products = state.data.products
              .where(
                (p) =>
                    (!lowOnly || p.isLowStock) &&
                    (p.name.toLowerCase().contains(query.toLowerCase()) ||
                        p.barcode.contains(query)),
              )
              .toList();
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1200 : 960),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s4,
                  AppSpacing.s3,
                  AppSpacing.s4,
                  wide ? AppSpacing.s4 : 96,
                ),
                child: Column(
                  children: [
                    _Header(
                      query: query,
                      lowOnly: lowOnly,
                      count: products.length,
                      onQuery: (value) => setState(() => query = value),
                      onLowOnly: (value) => setState(() => lowOnly = value),
                    ),
                    if (state.loading && products.isEmpty)
                      const SizedBox(height: 320, child: AppLoadingState()),
                    if (state.error != null)
                      SizedBox(
                        height: 240,
                        child: AppErrorState(
                          message: state.error!.lang,
                          onRetry: () => context.read<BusinessCubit>().load(),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s3),
                    Expanded(
                      child: products.isEmpty
                          ? _EmptyProducts(query: query.isEmpty ? null : query)
                          : wide
                              ? _ProductsTable(products: products)
                              : _ProductsCards(products: products),
                    ),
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

class _Header extends StatelessWidget {
  final String query;
  final bool lowOnly;
  final int count;
  final ValueChanged<String> onQuery;
  final ValueChanged<bool> onLowOnly;

  const _Header({
    required this.query,
    required this.lowOnly,
    required this.count,
    required this.onQuery,
    required this.onLowOnly,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final search = TextField(
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: AppIcon(AppIcons.search),
        hintText: 'simple.product_search'.lang,
      ),
      onChanged: onQuery,
    );
    // شيبسين زي الرئيسية: «الكل» هو الافتراضي، وجنبه فلتر النواقص.
    final filter = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _FilterPill(
          label: 'الكل',
          selected: !lowOnly,
          onTap: () => onLowOnly(false),
        ),
        const SizedBox(width: AppSpacing.s2),
        _FilterPill(
          label: 'simple.low_stock'.lang,
          selected: lowOnly,
          onTap: () => onLowOnly(true),
        ),
      ],
    );
    // العربي بيفرّق بين الواحد والجمع، فمفيش «٦ المنتجات».
    final productsLabel = count == 0
        ? 'مفيش منتجات'
        : count == 1
            ? 'صنف واحد'
            : count <= 10
                ? '${arabicNumber(count)} أصناف'
                : '${arabicNumber(count)} صنف';
    final countText = Text(
      productsLabel,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final addButton = FilledButton.icon(
      onPressed: () => openProductEditor(context),
      icon: AppIcon(AppIcons.add, size: 18),
      label: Text('simple.add_product'.lang),
    );
    return LayoutBuilder(
      builder: (context, box) {
        // الموبايل: البحث لوحده فوق، وأدوات الفلترة تحته.
        if (box.maxWidth < 700) {
          return Column(
            children: [
              search,
              const SizedBox(height: AppSpacing.s2),
              Row(
                children: [
                  filter,
                  const SizedBox(width: AppSpacing.s2),
                  countText
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            SizedBox(width: 280, child: search),
            const SizedBox(width: AppSpacing.s2),
            filter,
            const SizedBox(width: AppSpacing.s3),
            countText,
            const Spacer(),
            addButton,
          ],
        );
      },
    );
  }
}

class _ProductsTable extends StatelessWidget {
  final List<ProductEntity> products;
  const _ProductsTable({required this.products});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final money = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: [ui.FontFeature.tabularFigures()],
    );
    return AppDataTable(
      dense: true,
      onRowTap: (index) =>
          openProductEditor(context, productId: products[index].id),
      columns: const [
        AppTableColumn(label: 'المنتج', flex: 5),
        AppTableColumn(label: 'الباركود', flex: 3),
        AppTableColumn(label: 'الكمية', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'سعر الشراء', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'سعر البيع', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'الحالة', flex: 2),
        AppTableColumn(label: 'إجراءات', flex: 3),
      ],
      rows: [
        for (final product in products)
          [
            Text(
              product.name,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              product.barcode.isEmpty ? '—' : product.barcode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(arabicNumber(product.stockQuantity),
                maxLines: 1, style: money),
            Text(
              product.buyPrice.money,
              maxLines: 1,
              style: money,
            ),
            Text(
              product.sellPrice.money,
              maxLines: 1,
              style: money,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'تعديل',
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      openProductEditor(context, productId: product.id),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'حركة الصنف',
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => context.push(
                      '${AppRoutes.stockMovements}?product=${product.id}'),
                  icon: const Icon(Icons.swap_vert),
                ),
              ],
            ),
            // الحالة بلون: أحمر خلص، برتقالي قرب يخلص، رمادي متوفر.
            Text(
              product.stockQuantity <= 0
                  ? 'خلص'
                  : product.isLowStock
                      ? 'قرب يخلص'
                      : 'متوفر',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: product.stockQuantity <= 0
                    ? theme.colorScheme.error
                    : product.isLowStock
                        ? theme.colorScheme.tertiary
                        : theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
      ],
    );
  }
}

class _ProductsCards extends StatelessWidget {
  final List<ProductEntity> products;
  const _ProductsCards({required this.products});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: products.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s2),
      itemBuilder: (context, index) => _ProductRow(
        product: products[index],
        onTap: () => openProductEditor(context, productId: products[index].id),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final ProductEntity product;
  final VoidCallback onTap;
  const _ProductRow({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final low = product.isLowStock;
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${'simple.quantity'.lang}: ${product.stockQuantity}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: low
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Text(
                product.sellPrice.money,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: [ui.FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  final String? query;
  const _EmptyProducts({this.query});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              query == null ? Icons.inventory_2_outlined : Icons.search_off,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              query == null
                  ? 'simple.first_product'.lang
                  : 'simple.no_products'.lang,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            if (query == null) ...[
              const SizedBox(height: AppSpacing.s1),
              Text(
                'simple.first_product_hint'.lang,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              FilledButton.icon(
                onPressed: () => openProductEditor(context),
                icon: AppIcon(AppIcons.add, size: 18),
                label: Text('simple.add_product'.lang),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// شيبس فلتر محايد: المختار تعبئة خضراء فاتحة، زي شيبس الفواتير.
class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
