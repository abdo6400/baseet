import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:material_ui/material_ui.dart';

/// كارت الصنف في شبكة البيع.
///
/// السعر بأرقام صحيحة إلا لو فيه كسر فعلاً، وسطر الكمية بيبقى برتقالي
/// لما الصنف قليل بس، وهادي باقي الوقت.
class PosProductGridCard extends StatelessWidget {
  final ProductEntity product;
  final VoidCallback onAddToCart;
  const PosProductGridCard({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final soldOut = product.stockQuantity <= 0;
    final low = !soldOut && product.isLowStock;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              product.sellPrice.price,
              style: theme.textTheme.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${'simple.quantity'.lang}: '
              '${arabicNumber(product.stockQuantity)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: low ? scheme.tertiary : scheme.onSurfaceVariant,
                fontWeight: low ? FontWeight.w700 : null,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: soldOut ? null : onAddToCart,
              child: Text((soldOut ? 'simple.sold_out' : 'simple.add').lang),
            ),
          ],
        ),
      ),
    );
  }
}
