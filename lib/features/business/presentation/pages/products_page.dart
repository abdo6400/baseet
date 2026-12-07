import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import '../cubits/business_cubit.dart';

/// المخزون: بحث سريع، فلتر النواقص، وقائمة المنتجات بأسعارها وكمياتها.
/// زر الإضافة في الهيدر مش عايم فوق قائمة التنقل.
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('simple.products'.lang),
        actions: [
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<BusinessCubit>().load(),
            icon: const Icon(Icons.refresh),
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
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s4,
                      AppSpacing.s3,
                      AppSpacing.s4,
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search),
                              hintText: 'simple.product_search'.lang,
                            ),
                            onChanged: (value) => setState(() => query = value),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s2),
                        FilledButton.icon(
                          onPressed: () => context.push(AppRoutes.addProduct),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text('simple.add_product'.lang),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s4,
                      vertical: AppSpacing.s2,
                    ),
                    child: Row(
                      children: [
                        FilterChip(
                          label: Text('simple.low_stock'.lang),
                          selected: lowOnly,
                          onSelected: (value) =>
                              setState(() => lowOnly = value),
                        ),
                        const Spacer(),
                        Text(
                          '${products.length} ${'simple.products'.lang}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.s4),
                      child: Text(
                        state.error!.lang,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  Expanded(
                    child: products.isEmpty
                        ? _EmptyProducts(query: query.isEmpty ? null : query)
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.s4,
                              0,
                              AppSpacing.s4,
                              96,
                            ),
                            itemCount: products.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSpacing.s2),
                            itemBuilder: (context, index) => _ProductRow(
                              product: products[index],
                              onTap: () => context.push(
                                  AppRoutes.editProductPath(
                                      products[index].id)),
                            ),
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
                '${product.sellPrice.toStringAsFixed(2)} ${'pos_currency'.lang}',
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
                onPressed: () => context.push(AppRoutes.addProduct),
                icon: const Icon(Icons.add, size: 18),
                label: Text('simple.add_product'.lang),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
