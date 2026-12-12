import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/catalog/domain/entities/product_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/common/widgets/kit/app_card.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/theme/tokens/app_semantic_colors.dart';
import 'package:baseet/core/utils/app_icons.dart';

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

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: soldOut ? null : onAddToCart,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (soldOut || low)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: StatusChip(
                        label: soldOut
                            ? 'simple.sold_out'.lang
                            : '${arabicNumber(product.stockQuantity)}',
                        tone: soldOut ? ChipTone.danger : ChipTone.warning,
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: MoneyText(product.sellPrice, size: 19)),
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: soldOut ? scheme.surfaceContainer : scheme.primary,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.add,
                        size: 15,
                        color: soldOut
                            ? scheme.onSurfaceVariant
                            : scheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
