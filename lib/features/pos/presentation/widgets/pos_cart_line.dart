import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// سطر في جدول السلة: الكمية والسعر خانات بتتكتب، مش أزرار زيادة ونقص.
///
/// الأرقام جوه الخانات لاتينية لأنها بتتكتب من الكيبورد، وكل رقم بيتعرض
/// كلام (الإجمالي وسطر السطر) بيفضل عربي-هندي زي باقي البرنامج.
class PosCartLine extends StatefulWidget {
  const PosCartLine({super.key, required this.item});

  final CartItemEntity item;

  @override
  State<PosCartLine> createState() => _PosCartLineState();
}

class _PosCartLineState extends State<PosCartLine> {
  late final _quantity = TextEditingController(text: '${widget.item.quantity}');
  late final _price =
      TextEditingController(text: _plain(widget.item.customPrice));
  final _quantityFocus = FocusNode(debugLabel: 'cart-qty');
  final _priceFocus = FocusNode(debugLabel: 'cart-price');

  static String _plain(double value) {
    final whole = value == value.roundToDouble();
    return whole ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }

  @override
  void initState() {
    super.initState();
    // الخانة بتتحفظ لما تسيبها، مش مع كل حرف، عشان السطر مايتقفلش
    // وإنت لسه بتكتب.
    _quantityFocus.addListener(() {
      if (!_quantityFocus.hasFocus) _commitQuantity();
    });
    _priceFocus.addListener(() {
      if (!_priceFocus.hasFocus) _commitPrice();
    });
  }

  @override
  void didUpdateWidget(covariant PosCartLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_quantityFocus.hasFocus) {
      final text = '${widget.item.quantity}';
      if (_quantity.text != text) _quantity.text = text;
    }
    if (!_priceFocus.hasFocus) {
      final text = _plain(widget.item.customPrice);
      if (_price.text != text) _price.text = text;
    }
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    _quantityFocus.dispose();
    _priceFocus.dispose();
    super.dispose();
  }

  void _commitQuantity() {
    final value = int.tryParse(_quantity.text.trim());
    if (value == null || value <= 0) {
      _quantity.text = '${widget.item.quantity}';
      return;
    }
    if (value == widget.item.quantity) return;
    context
        .read<CartBloc>()
        .add(UpdateItemQuantityEvent(widget.item.product.id, value));
  }

  void _commitPrice() {
    final value = double.tryParse(_price.text.trim());
    if (value == null || !value.isFinite || value < 0) {
      _price.text = _plain(widget.item.customPrice);
      return;
    }
    final rounded = Money.round(value);
    if (rounded == widget.item.customPrice) return;
    context
        .read<CartBloc>()
        .add(UpdateItemPriceEvent(widget.item.product.id, rounded));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = widget.item;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                item.subtotal.money,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        _box(
          theme: theme,
          controller: _quantity,
          focus: _quantityFocus,
          width: 52,
          tooltip: 'simple.quantity'.lang,
          allowDecimal: false,
          onSubmitted: (_) => _commitQuantity(),
        ),
        const SizedBox(width: AppSpacing.s2),
        _box(
          theme: theme,
          controller: _price,
          focus: _priceFocus,
          width: 88,
          tooltip: 'pos_currency'.lang,
          allowDecimal: true,
          onSubmitted: (_) => _commitPrice(),
        ),
        IconButton(
          iconSize: 18,
          tooltip: 'simple.remove_line'.lang,
          onPressed: () => context
              .read<CartBloc>()
              .add(RemoveProductFromCartEvent(item.product.id)),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }

  Widget _box({
    required ThemeData theme,
    required TextEditingController controller,
    required FocusNode focus,
    required double width,
    required String tooltip,
    required bool allowDecimal,
    required ValueChanged<String> onSubmitted,
  }) {
    final scheme = theme.colorScheme;
    return SizedBox(
      width: width,
      height: 34,
      child: TextField(
        controller: controller,
        focusNode: focus,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
        textInputAction: TextInputAction.done,
        onSubmitted: onSubmitted,
        style: theme.textTheme.bodyMedium
            ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            allowDecimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
          ),
        ],
        decoration: InputDecoration(
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          hintText: tooltip,
          hintStyle: theme.textTheme.labelSmall
              ?.copyWith(color: scheme.onSurfaceVariant),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: scheme.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: scheme.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: scheme.primary, width: 1.6),
          ),
        ),
      ),
    );
  }
}
