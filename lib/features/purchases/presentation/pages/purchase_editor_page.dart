import 'package:go_router/go_router.dart';
import 'package:baseet/core/common/widgets/desktop/editor_overlay.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';

import '../cubits/purchase_editor_cubit.dart';

import 'package:baseet/core/utils/money.dart';

/// فاتورة شراء جديدة: مورد، أصناف بكمياتها وتكلفتها، وبعدين المدفوع.

/// فاتورة شراء جديدة: حوار على الديسكتوب، وصفحة كاملة على الموبايل.
Future<bool?> openPurchaseEditor(BuildContext context) async {
  if (!AppBreakpoints.isDesktop(context)) {
    return context.push<bool>(AppRoutes.newPurchase);
  }
  return showEditorOverlay<bool>(
    context,
    maxWidth: 760,
    child: BlocProvider(
      create: (_) => sl<PurchaseEditorCubit>()..load(),
      child: const PurchaseEditorPage(embedded: true),
    ),
  );
}

/// حفظ الفاتورة، وأي خطأ بيظهر للمستخدم على طول.
Future<void> _submitPurchase(BuildContext context) async {
  final cubit = context.read<PurchaseEditorCubit>();
  final error = await cubit.submit();
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error.lang)));
  }
}

class PurchaseEditorPage extends StatefulWidget {
  /// لما بتفتح جوه حوار على الديسكتوب: عنوان، محتوى، وشريط أزرار تحت.
  final bool embedded;
  const PurchaseEditorPage({super.key, this.embedded = false});

  @override
  State<PurchaseEditorPage> createState() => _PurchaseEditorPageState();
}

class _PurchaseEditorPageState extends State<PurchaseEditorPage> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _paid = TextEditingController(text: '0');

  @override
  void dispose() {
    _search.dispose();
    _paid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = BlocConsumer<PurchaseEditorCubit, PurchaseEditorState>(
      listenWhen: (previous, current) => current.saving != previous.saving,
      listener: (context, state) {
        if (state.saving || state.error != null) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('purchases.saved'.lang)));
        Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final wide = AppBreakpoints.isDesktop(context);
        final lines = _LinesPanel(
          state: state,
          paid: _paid,
          showSave: !widget.embedded,
        );
        final picker = _ProductPicker(search: _search, state: state);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: wide
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.s4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: SingleChildScrollView(child: lines),
                        ),
                        const SizedBox(width: AppSpacing.s4),
                        Expanded(flex: 2, child: picker),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.s4),
                    children: [
                      // على الموبايل: المورد الأول، بعدين الأصناف، بعدين الحساب.
                      _SupplierField(state: state),
                      const SizedBox(height: AppSpacing.s3),
                      SizedBox(
                        height: _pickerHeight(state.products.length),
                        child: picker,
                      ),
                      const SizedBox(height: AppSpacing.s3),
                      _LinesPanel(
                        state: state,
                        paid: _paid,
                        showSupplier: false,
                      ),
                    ],
                  ),
          ),
        );
      },
    );
    if (!widget.embedded) {
      return Scaffold(
        appBar: AppBar(title: Text('purchases.new_purchase'.lang)),
        body: body,
      );
    }
    // جوه الحوار: نفس شكل باقي الحوارات — عنوان، محتوى، وشريط أزرار في الآخر.
    return BlocBuilder<PurchaseEditorCubit, PurchaseEditorState>(
      builder: (context, state) {
        final theme = Theme.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'purchases.new_purchase'.lang,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'common_cancel'.lang,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
            Flexible(child: body),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text('common_cancel'.lang),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: state.saving
                        ? null
                        : () => _submitPurchase(context),
                    icon: const Icon(Icons.check),
                    label: Text(
                      state.saving
                          ? 'purchases.saving'.lang
                          : 'purchases.save_purchase'.lang,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// طول قايمة الأصناف على الموبايل: بقت على قد سطور كاملة،
/// عشان مفيش سطر بيتقطع نصه في الآخر.
double _pickerHeight(int products) {
  // نفس الارتفاع اللي بنفرضه على السطر تحت، فالطول بيطلع على سطر كامل دايمًا.
  const search = 84.0;
  const row = 72.0;
  const maxRows = 3;
  final rows = products < maxRows ? products : maxRows;
  return search + row * rows;
}

class _LinesPanel extends StatelessWidget {
  final PurchaseEditorState state;
  final TextEditingController paid;
  final bool showSupplier;
  final bool showSave;
  const _LinesPanel({
    required this.state,
    required this.paid,
    this.showSupplier = true,
    this.showSave = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<PurchaseEditorCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showSupplier) _SupplierField(state: state),
        if (state.lines.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.s4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(
              (showSupplier
                      ? 'purchases.pick_products'
                      : 'purchases.pick_products_phone')
                  .lang,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              children: [
                for (final line in state.lines)
                  _LineRow(
                    line: line,
                    onQuantity: cubit.changeQuantity,
                    onCost: cubit.setUnitCost,
                  ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.s3),
        Row(
          children: [
            Expanded(
              child: Text('${'purchases.total'.lang}: ${state.total.money}'),
            ),
            Text('${'purchases.remaining'.lang}: ${state.remaining.money}'),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        Row(
          children: [
            SegmentedButton<String>(
              // الأحمر عندنا معناه خطر (مديونية متأخرة/مخزون قليل)،
              // فالمختار هنا بلون التطبيق الأساسي.
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: theme.colorScheme.primary,
                selectedForegroundColor: theme.colorScheme.onPrimary,
              ),
              segments: [
                ButtonSegment(
                  value: 'cash',
                  label: Text('purchases.cash'.lang),
                ),
                ButtonSegment(
                  value: 'debt',
                  label: Text('purchases.credit'.lang),
                ),
              ],
              selected: {state.paymentMethod},
              onSelectionChanged: (selection) =>
                  cubit.setPaymentMethod(selection.first),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: TextField(
                controller: paid,
                enabled: state.paymentMethod == 'debt',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'purchases.paid'.lang,
                  border: const OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitPurchase(context),
                onChanged: (value) =>
                    cubit.setPaidAmount(double.tryParse(value.trim()) ?? 0),
              ),
            ),
          ],
        ),
        if (state.error != null) ...[
          const SizedBox(height: AppSpacing.s2),
          Text(
            state.error!.lang,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        if (showSave) ...[
          const SizedBox(height: AppSpacing.s4),
          FilledButton.icon(
            onPressed: state.saving ? null : () => _submitPurchase(context),
            icon: const Icon(Icons.save_outlined),
            label: Text(
              state.saving
                  ? 'purchases.saving'.lang
                  : 'purchases.save_purchase'.lang,
            ),
          ),
        ],
      ],
    );
  }
}

/// اختيار المورد، وفيه اللي علينا له لو عليه فلوس.
class _SupplierField extends StatelessWidget {
  final PurchaseEditorState state;
  const _SupplierField({required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PurchaseEditorCubit>();
    return DropdownButtonFormField<String>(
      initialValue: state.supplierId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'purchases.supplier'.lang,
        hintText: 'purchases.choose_supplier'.lang,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final supplier in state.suppliers)
          DropdownMenuItem(
            value: supplier.id,
            child: Text(
              supplier.totalDebt > 0
                  ? '${supplier.name} — ${supplier.totalDebt.money}'
                  : supplier.name,
            ),
          ),
      ],
      onChanged: (value) {
        if (value != null) cubit.pickSupplier(value);
      },
    );
  }
}

class _LineRow extends StatelessWidget {
  final PurchaseEditorLine line;
  final void Function(String productId, int delta) onQuantity;
  final void Function(String productId, double cost) onCost;
  const _LineRow({
    required this.line,
    required this.onQuantity,
    required this.onCost,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.productName, style: theme.textTheme.titleSmall),
                Text(
                  line.total.money,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => onQuantity(line.productId, -1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${line.quantity}', style: theme.textTheme.titleMedium),
          IconButton(
            onPressed: () => onQuantity(line.productId, 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
          SizedBox(
            width: 110,
            child: TextFormField(
              key: ValueKey('cost-${line.productId}-${line.unitCost}'),
              initialValue: line.unitCost.toStringAsFixed(2),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'purchases.cost'.lang,
                isDense: true,
              ),
              onFieldSubmitted: (value) =>
                  onCost(line.productId, double.tryParse(value.trim()) ?? 0),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductPicker extends StatefulWidget {
  final TextEditingController search;
  final PurchaseEditorState state;
  const _ProductPicker({required this.search, required this.state});

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<PurchaseEditorCubit>();
    final state = widget.state;
    final query = _query.trim();
    final products = query.isEmpty
        ? state.products
        : state.products
              .where((p) => p.name.contains(query) || p.barcode.contains(query))
              .toList();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: widget.search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              labelText: 'purchases.search_product'.lang,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s4),
                      child: Text(
                        // فرق بين «مفيش مخزون خالص» و«بحثك ملقاش حاجة».
                        (query.isEmpty
                                ? 'purchases.no_products_yet'
                                : 'purchases.no_products')
                            .lang,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                // ارتفاع القايمة على قد سطور كاملة، فمافيش سطر
                // بيتقطع نصه عند حد السكرول.
                : LayoutBuilder(
                    builder: (context, constraints) {
                      const row = 72.0;
                      final rows = (constraints.maxHeight / row).floor().clamp(
                        1,
                        99,
                      );
                      return Align(
                        alignment: AlignmentDirectional.topCenter,
                        child: SizedBox(
                          height: rows * row,
                          child: ListView.builder(
                            itemExtent: row,
                            itemCount: products.length,
                            itemBuilder: (context, index) {
                              final ProductEntity product = products[index];
                              // Material لوحده عشان ضغطة الصنف تبان (الخلفية جوه Container)،
                              // والطول ثابت عشان آخر سطر مايتقطعش نصه.
                              return SizedBox(
                                height: 72,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: ListTile(
                                    dense: true,
                                    title: Text(product.name),
                                    subtitle: Text(
                                      '${'purchases.stock'.lang}: ${product.stockQuantity}'
                                      ' • ${product.buyPrice.money}',
                                    ),
                                    trailing: const Icon(Icons.add, size: 18),
                                    onTap: () => cubit.addProduct(product),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
