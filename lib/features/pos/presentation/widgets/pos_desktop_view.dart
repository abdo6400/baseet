import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_state.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_event.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_state.dart';

/// كاشير الديسكتوب: بحث في النص، Enter يضيف أول نتيجة، F2 دفع، F4 يرجع للبحث.
/// المنتجات في جدول طويل على اليمين والسلة ثابتة على الشمال.
class PosDesktopView extends StatefulWidget {
  final TextEditingController searchController;
  const PosDesktopView({super.key, required this.searchController});

  @override
  State<PosDesktopView> createState() => _PosDesktopViewState();
}

class _PosDesktopViewState extends State<PosDesktopView> {
  final FocusNode _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
  }

  void _addProduct(ProductEntity product) {
    final inCart = context
        .read<CartBloc>()
        .state
        .items
        .where((item) => item.product.id == product.id)
        .fold<int>(0, (sum, item) => sum + item.quantity);
    if (inCart >= product.stockQuantity) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('simple.stock_limit'.lang)));
      return;
    }
    context.read<CartBloc>().add(AddProductToCartEvent(product));
  }

  void _submitSearch(String value) {
    final products = context.read<PosCatalogBloc>().state.products;
    if (products.isEmpty) return;
    // الباركود بالظبط بياخد الأولوية، وإلا أول نتيجة في البحث.
    final match = products.firstWhere(
      (p) => p.barcode == value.trim(),
      orElse: () => products.first,
    );
    _addProduct(match);
    widget.searchController.clear();
    context.read<PosCatalogBloc>().add(const SearchCatalogEvent(''));
    _searchFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.f2): _CheckoutIntent(),
        SingleActivator(LogicalKeyboardKey.f4): _FocusSearchIntent(),
      },
      child: Actions(
        actions: {
          _CheckoutIntent: CallbackAction<_CheckoutIntent>(
            onInvoke: (_) {
              if (context.read<CartBloc>().state.items.isNotEmpty) {
                context.push(AppRoutes.checkout);
              }
              return null;
            },
          ),
          _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
            onInvoke: (_) {
              _searchFocus.requestFocus();
              return null;
            },
          ),
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                  child: _ProductsPanel(
                searchController: widget.searchController,
                searchFocus: _searchFocus,
                onAdd: _addProduct,
                onSubmitSearch: _submitSearch,
              )),
              const SizedBox(width: AppSpacing.s4),
              SizedBox(width: 360, child: _CartPanel()),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutIntent extends Intent {
  const _CheckoutIntent();
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

class _ProductsPanel extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<ProductEntity> onAdd;
  final ValueChanged<String> onSubmitSearch;

  const _ProductsPanel({
    required this.searchController,
    required this.searchFocus,
    required this.onAdd,
    required this.onSubmitSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<PosCatalogBloc, PosCatalogState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: searchController,
              focusNode: searchFocus,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: onSubmitSearch,
              onChanged: (q) =>
                  context.read<PosCatalogBloc>().add(SearchCatalogEvent(q)),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'simple.product_search'.lang,
                suffixIcon: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s2,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      'Enter يضيف · F2 دفع · F4 بحث',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            if (state.categories.isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final category in state.categories)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.s2,
                        ),
                        child: ChoiceChip(
                          label: Text(category.name),
                          selected: state.selectedCategoryId == category.id,
                          onSelected: (_) => context
                              .read<PosCatalogBloc>()
                              .add(SelectCategoryEvent(category.id)),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.s2),
            if (state.status == PosCatalogStatus.loading &&
                state.products.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else
              Expanded(
                child: _ProductRows(products: state.products, onAdd: onAdd),
              ),
          ],
        );
      },
    );
  }
}

class _ProductRows extends StatelessWidget {
  final List<ProductEntity> products;
  final ValueChanged<ProductEntity> onAdd;
  const _ProductRows({required this.products, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (products.isEmpty) {
      return Center(child: Text('simple.no_products'.lang));
    }
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: ListView.separated(
        itemCount: products.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
        itemBuilder: (context, index) {
          final product = products[index];
          final soldOut = product.stockQuantity <= 0;
          return InkWell(
            onTap: soldOut ? null : () => onAdd(product),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s2,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: soldOut
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${product.stockQuantity}',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: product.isLowStock
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${product.sellPrice.toStringAsFixed(2)} ${'pos_currency'.lang}',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  IconButton(
                    onPressed: soldOut ? null : () => onAdd(product),
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    tooltip: 'simple.add'.lang,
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

class _CartPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cart) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Row(
                  children: [
                    Text(
                      'simple.cart'.lang,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Text(
                      '${cart.totalItemCount}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    if (cart.items.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            context.read<CartBloc>().add(ClearCartEvent()),
                        child: Text('simple.clear'.lang),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              Expanded(
                child: cart.items.isEmpty
                    ? Center(
                        child: Text(
                          'simple.cart_empty'.lang,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s3,
                        ),
                        itemCount: cart.items.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        itemBuilder: (context, index) {
                          final item = cart.items[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.s2,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.product.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                      Text(
                                        item.subtotal.toStringAsFixed(2),
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  iconSize: 18,
                                  onPressed: () => context
                                      .read<CartBloc>()
                                      .add(UpdateItemQuantityEvent(
                                        item.product.id,
                                        item.quantity - 1,
                                      )),
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text('${item.quantity}'),
                                IconButton(
                                  iconSize: 18,
                                  onPressed: () => context
                                      .read<CartBloc>()
                                      .add(UpdateItemQuantityEvent(
                                        item.product.id,
                                        item.quantity + 1,
                                      )),
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text('simple.total'.lang,
                            style: theme.textTheme.bodyMedium),
                        const Spacer(),
                        Text(
                          '${cart.totalPrice.toStringAsFixed(2)} ${'pos_currency'.lang}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                            fontFeatures: [ui.FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    FilledButton(
                      onPressed: cart.items.isEmpty
                          ? null
                          : () => context.push(AppRoutes.checkout),
                      child: Text('simple.checkout'.lang),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
