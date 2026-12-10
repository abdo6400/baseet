import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/features/licensing/presentation/license_gate.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/motion/fade_slide_in.dart';
import 'package:baseet/core/common/motion/pulse_on_change.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/theme/app_motion.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_state.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_event.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_state.dart';
import 'package:baseet/features/pos/presentation/widgets/pos_backup_line.dart';
import 'package:baseet/features/pos/presentation/widgets/pos_cart_line.dart';
import 'package:baseet/core/utils/money.dart';

/// كاشير الديسكتوب: بحث في النص، Enter يضيف أول نتيجة، F2 دفع، F4 يرجع للبحث.
/// الأصناف شبكة كروت مضغوطة، وفي زر تبديل لسطور للي بيشتغل بالباركود،
/// والسلة ثابتة على جنب الشاشة.
class PosDesktopView extends StatefulWidget {
  final TextEditingController searchController;
  const PosDesktopView({super.key, required this.searchController});

  @override
  State<PosDesktopView> createState() => _PosDesktopViewState();
}

class _PosDesktopViewState extends State<PosDesktopView> {
  final FocusNode _searchFocus = FocusNode();

  // الافتراضي شبكة كروت؛ اللي بيشتغل بالباركود بيبدلها سطور.
  bool _asGrid = true;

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
            onInvoke: (_) async {
              if (context.read<CartBloc>().state.items.isEmpty) return null;
              if (!await allowNewRecord(context)) return null;
              if (!context.mounted) return null;
              context.push(AppRoutes.checkout);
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
          padding: const EdgeInsets.all(AppSpacing.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ProductsPanel(
                  searchController: widget.searchController,
                  searchFocus: _searchFocus,
                  onAdd: _addProduct,
                  onSubmitSearch: _submitSearch,
                  asGrid: _asGrid,
                  onToggleLayout: () => setState(() => _asGrid = !_asGrid),
                ),
              ),
              const SizedBox(width: AppSpacing.s4),
              SizedBox(width: 460, child: _CartPanel()),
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
  final bool asGrid;
  final VoidCallback onToggleLayout;

  const _ProductsPanel({
    required this.searchController,
    required this.searchFocus,
    required this.onAdd,
    required this.onSubmitSearch,
    required this.asGrid,
    required this.onToggleLayout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<PosCatalogBloc, PosCatalogState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    focusNode: searchFocus,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: onSubmitSearch,
                    onChanged: (q) => context.read<PosCatalogBloc>().add(
                          SearchCatalogEvent(q),
                        ),
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      // نفس لغة الديسكتوب: خلفية بيضا، حد رفيع، ركن 10.
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.s3,
                        ),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: AppIcon(AppIcons.search, size: 18),
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      hintText: 'simple.product_search'.lang,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Tooltip(
                  message: asGrid ? 'عرض سطور' : 'عرض شبكة',
                  child: OutlinedButton(
                    onPressed: onToggleLayout,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s3,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Icon(
                      asGrid ? Icons.view_list_outlined : Icons.grid_view,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s1),
            // الاختصارات ورا أيقونة صغيرة بدل سطر مكتوب على الشاشة.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Tooltip(
                message: 'Enter يضيف · F2 دفع · F4 بحث',
                child: Icon(
                  Icons.keyboard_outlined,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            if (state.categories.isNotEmpty)
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final category in state.categories)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.s2,
                        ),
                        child: _CategoryChip(
                          label: category.name,
                          selected: state.selectedCategoryId == category.id,
                          onTap: () => context.read<PosCatalogBloc>().add(
                                SelectCategoryEvent(category.id),
                              ),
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
                child: asGrid
                    ? _ProductGrid(products: state.products, onAdd: onAdd)
                    : _ProductRows(products: state.products, onAdd: onAdd),
              ),
          ],
        );
      },
    );
  }
}

/// شيبس فلتر بشكل محايد: المختار رمادي هادي، والأخضر محجوز للأكشن الأساسي.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
      color:
          selected ? scheme.onSurface.withValues(alpha: 0.10) : scheme.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: AppSpacing.s2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? scheme.onSurface.withValues(alpha: 0.35)
                  : scheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurface,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// شبكة كروت مضغوطة: الاسم، السعر، والكمية في لمحة.
/// عدد الأعمدة بيتحدد من عرض الشاشة (حوالي 5-6 على ويندوز).
class _ProductGrid extends StatelessWidget {
  final List<ProductEntity> products;
  final ValueChanged<ProductEntity> onAdd;
  const _ProductGrid({required this.products, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return Center(child: Text('simple.no_products'.lang));
    }
    return GridView.builder(
      padding: EdgeInsets.zero,
      // على 1280 ده بيطلع ٤ أعمدة عرض ١٧٠ بكسل بدل ٥ أعمدة ضيقة،
      // فالاسم العربي بياخد سطر واحد أكتر والضغط بالإصبع أسهل.
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisExtent: 114,
        crossAxisSpacing: AppSpacing.s2,
        mainAxisSpacing: AppSpacing.s2,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _ProductCard(
          key: ValueKey(product.id),
          product: product,
          onAdd: onAdd,
        );
      },
    );
  }
}

/// بيمنع الوحدة إنها تنزل لوحدها سطر: «500 جم» بتفضل كلمة واحدة
/// بمسافة غير قابلة للكسر.
String _keepUnitWithNumber(String name) {
  return name.replaceAllMapped(
    RegExp(r'(\d)\s+(\S{1,4})$'),
    (match) => '${match[1]}\u00A0${match[2]}',
  );
}

/// كارت صنف في شبكة الكاشير. الضغطة بتصغّر الكارت لحظة وبعدين بتلمّع
/// الحدود بلون البراند ~0.4 ثانية، فالكاشير يشوف إن الصنف دخل السلة.
class _ProductCard extends StatefulWidget {
  const _ProductCard({super.key, required this.product, required this.onAdd});

  final ProductEntity product;
  final ValueChanged<ProductEntity> onAdd;

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _pressed = false;
  bool _justAdded = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _handleTap() {
    if (widget.product.stockQuantity <= 0) return;
    HapticFeedback.selectionClick();
    widget.onAdd(widget.product);
    setState(() => _justAdded = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => _justAdded = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;
    final soldOut = product.stockQuantity <= 0;

    return AnimatedScale(
      scale: _pressed ? 0.96 : (_justAdded ? 1.015 : 1),
      duration: AppMotion.fast,
      curve: AppMotion.ease,
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: theme.colorScheme.primary.withValues(alpha: 0.06),
          onTap: soldOut ? null : _handleTap,
          onTapDown: soldOut ? null : (_) => setState(() => _pressed = true),
          onTapUp: soldOut ? null : (_) => setState(() => _pressed = false),
          onTapCancel: soldOut ? null : () => setState(() => _pressed = false),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.ease,
            padding: const EdgeInsets.all(AppSpacing.s3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: _justAdded
                  ? theme.colorScheme.primary.withValues(alpha: 0.06)
                  : null,
              border: Border.all(
                color: _justAdded
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: _justAdded ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // مساحة الاسم ثابتة على سطرين عشان كل الكروت تبقى بنفس الارتفاع.
                // مساحة الاسم سطرين دايمًا، فالسعر في كل كروت السطر
                // بيقعد على نفس الخط.
                SizedBox(
                  height: 40,
                  child: Text(
                    _keepUnitWithNumber(product.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: soldOut
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const Spacer(),
                // السعر أهم رقم في الكارت: 20، أسود، أرقام بعرض واحد.
                Text(
                  // أرقام صحيحة على الكروت، والكسر بس لو فيه كسر فعلاً.
                  product.sellPrice.price,
                  maxLines: 1,
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: soldOut
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                    fontFeatures: [ui.FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  soldOut
                      ? 'خلص'
                      : '${'simple.quantity'.lang}: '
                          '${arabicNumber(product.stockQuantity)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    // الأحمر للخطر (خلص)، والبرتقالي للتحذير (قرب يخلص).
                    color: soldOut
                        ? theme.colorScheme.error
                        : product.isLowStock
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.onSurfaceVariant,
                    fontWeight: soldOut ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
            hoverColor: theme.colorScheme.primary.withValues(alpha: 0.05),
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
                      arabicNumber(product.stockQuantity),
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
                      product.sellPrice.money,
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
                    icon: AppIcon(AppIcons.add, size: 20),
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
  const _CartPanel();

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
                    AppIcon(AppIcons.cart, size: 18),
                    const SizedBox(width: AppSpacing.s1),
                    Text(
                      'simple.cart'.lang,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    PulseOnChange(
                      value: cart.totalItemCount,
                      child: Text(
                        arabicNumber(cart.totalItemCount),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (cart.items.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            context.read<CartBloc>().add(ClearCartEvent()),
                        child: Text('simple.clear_cart'.lang),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              // رأس الأعمدة: هو اللي بيخلي السلة تقرا جدول مش خانات طايرة.
              if (cart.items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s3,
                    vertical: AppSpacing.s1,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'simple.pos_col_item'.lang,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: PosCartColumns.gap),
                      SizedBox(
                        width: PosCartColumns.quantity,
                        child: Text(
                          'simple.pos_col_qty'.lang,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: PosCartColumns.gap),
                      SizedBox(
                        width: PosCartColumns.price,
                        child: Text(
                          'simple.pos_col_price'.lang,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: PosCartColumns.gap),
                      SizedBox(
                        width: PosCartColumns.total,
                        child: Text(
                          'simple.total'.lang,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      SizedBox(width: PosCartColumns.remove),
                    ],
                  ),
                ),
              Expanded(
                child: cart.items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(
                                AppIcons.cart,
                                size: 24,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: AppSpacing.s2),
                              Text(
                                'simple.cart_empty'.lang,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s1),
                              Text(
                                'دوس على صنف يتحط في السلة',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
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
                          return FadeSlideIn(
                            key: ValueKey(item.product.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.s1,
                              ),
                              child: PosCartLine(item: item),
                            ),
                          );
                        },
                      ),
              ),
              const PosBackupLine(),
              // الإجمالي في شريط غامق لوحده، عشان العين تروح له الأول.
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s4,
                  AppSpacing.s4,
                  AppSpacing.s4,
                  AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(AppRadius.lg),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'simple.total'.lang,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimary.withValues(
                              alpha: 0.8,
                            ),
                          ),
                        ),
                        const Spacer(),
                        PulseOnChange(
                          value: cart.totalPrice,
                          scale: 1.06,
                          child: Text(
                            cart.totalPrice.price,
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              color: theme.colorScheme.onPrimary,
                              fontFeatures: [ui.FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.onPrimary,
                          foregroundColor: theme.colorScheme.primary,
                          // المقفول مايكونش أخضر على أخضر: أبيض شفاف
                          // ونصه أبيض باهت، فيفضل مقروء إنه زرار مش متاح.
                          disabledBackgroundColor: theme.colorScheme.onPrimary
                              .withValues(alpha: 0.18),
                          disabledForegroundColor: theme.colorScheme.onPrimary
                              .withValues(alpha: 0.65),
                        ),
                        onPressed: cart.items.isEmpty
                            ? null
                            : () async {
                                if (!await allowNewRecord(context)) return;
                                if (!context.mounted) return;
                                context.push(AppRoutes.checkout);
                              },
                        child: Text(
                          'simple.checkout'.lang,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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
