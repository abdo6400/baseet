import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/pos/domain/entities/cart_item_entity.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// عرض أعمدة جدول السلة: الكمية والسعر والإجمالي.
class PosCartColumns {
  static const double quantity = 52;
  static const double price = 88;
  static const double total = 76;
  static const double remove = 32;
  static const double gap = AppSpacing.s2;
}

/// سطر في جدول السلة: الكمية والسعر خانات بتتكتب، والإجمالي عمود لوحده.
///
/// والخانة بتكتب لاتيني وهي متحددة عليها (عشان الكتابة من الكيبورد
/// عادية)، وبترجع عربي-هندي لما تسيبها، فالسطر كله بيقرا بأرقام واحدة.
class PosCartLine extends StatefulWidget {
  const PosCartLine({super.key, required this.item});

  final CartItemEntity item;

  @override
  State<PosCartLine> createState() => _PosCartLineState();
}

class _PosCartLineState extends State<PosCartLine> {
  static const _western = '0123456789';
  static const _eastern = '٠١٢٣٤٥٦٧٨٩';

  late final _quantity = TextEditingController(text: _easternOf(_plainQty));
  late final _price = TextEditingController(text: _easternOf(_plainPrice));
  final _quantityFocus = FocusNode(debugLabel: 'cart-qty');
  final _priceFocus = FocusNode(debugLabel: 'cart-price');

  String get _plainQty => '${widget.item.quantity}';

  String get _plainPrice {
    final value = widget.item.customPrice;
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  static String _easternOf(String text) {
    var out = text;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(_western[i], _eastern[i]);
    }
    return out.replaceAll('.', '٫');
  }

  static String _westernOf(String text) {
    var out = text;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(_eastern[i], _western[i]);
    }
    return out.replaceAll('٫', '.').replaceAll('٬', '');
  }

  @override
  void initState() {
    super.initState();
    // الخانة بتتحفظ لما تسيبها، مش مع كل حرف، عشان السطر مايتقفلش
    // وإنت لسه بتكتب.
    _quantityFocus.addListener(() {
      if (_quantityFocus.hasFocus) {
        _toTyping(_quantity);
      } else {
        _commitQuantity();
      }
    });
    _priceFocus.addListener(() {
      if (_priceFocus.hasFocus) {
        _toTyping(_price);
      } else {
        _commitPrice();
      }
    });
  }

  void _toTyping(TextEditingController controller) {
    final latin = _westernOf(controller.text);
    controller.value = TextEditingValue(
      text: latin,
      selection: TextSelection(baseOffset: 0, extentOffset: latin.length),
    );
  }

  void _toRest(TextEditingController controller) {
    controller.text = _easternOf(_westernOf(controller.text));
  }

  @override
  void didUpdateWidget(covariant PosCartLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_quantityFocus.hasFocus) {
      final text = _easternOf(_plainQty);
      if (_quantity.text != text) _quantity.text = text;
    }
    if (!_priceFocus.hasFocus) {
      final text = _easternOf(_plainPrice);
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
    final value = int.tryParse(_westernOf(_quantity.text).trim());
    if (value == null || value <= 0) {
      _quantity.text = _easternOf(_plainQty);
      return;
    }
    _toRest(_quantity);
    if (value == widget.item.quantity) return;
    context.read<CartBloc>().add(
          UpdateItemQuantityEvent(widget.item.product.id, value),
        );
  }

  void _commitPrice() {
    final value = double.tryParse(_westernOf(_price.text).trim());
    if (value == null || !value.isFinite || value < 0) {
      _price.text = _easternOf(_plainPrice);
      return;
    }
    _toRest(_price);
    final rounded = Money.round(value);
    if (rounded == widget.item.customPrice) return;
    context.read<CartBloc>().add(
          UpdateItemPriceEvent(widget.item.product.id, rounded),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            item.product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: PosCartColumns.gap),
        _box(
          theme: theme,
          controller: _quantity,
          focus: _quantityFocus,
          width: PosCartColumns.quantity,
          allowDecimal: false,
          onSubmitted: (_) => _commitQuantity(),
        ),
        const SizedBox(width: PosCartColumns.gap),
        _box(
          theme: theme,
          controller: _price,
          focus: _priceFocus,
          width: PosCartColumns.price,
          allowDecimal: true,
          onSubmitted: (_) => _commitPrice(),
        ),
        const SizedBox(width: PosCartColumns.gap),
        SizedBox(
          width: PosCartColumns.total,
          child: Text(
            item.subtotal.money,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: PosCartColumns.remove,
          child: IconButton(
            iconSize: 18,
            tooltip: 'simple.remove_line'.lang,
            onPressed: () => context.read<CartBloc>().add(
                  RemoveProductFromCartEvent(item.product.id),
                ),
            icon: const Icon(Icons.close),
          ),
        ),
      ],
    );
  }

  Widget _box({
    required ThemeData theme,
    required TextEditingController controller,
    required FocusNode focus,
    required double width,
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
        keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
        textInputAction: TextInputAction.done,
        onSubmitted: onSubmitted,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            allowDecimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
          ),
        ],
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 8,
          ),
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
