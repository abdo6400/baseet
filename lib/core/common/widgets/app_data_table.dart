import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

/// عمود في جدول الديسكتوب.
class AppTableColumn {
  final String label;
  final int flex;
  final TextAlign align;
  const AppTableColumn({
    required this.label,
    this.flex = 2,
    this.align = TextAlign.start,
  });
}

/// جدول بيانات لكثافة الديسكتوب: سطور قصيرة، هيدر ثابت، والصف كله بيتضغط.
/// الموبايل بيفضل بالكروت، والجدول ده للشاشات الواسعة بس.
class AppDataTable extends StatelessWidget {
  final List<AppTableColumn> columns;
  final List<List<Widget>> rows;
  final void Function(int index)? onRowTap;
  final Widget? emptyState;

  /// true: الجدول بيملا الطول المتاح وبيعمل سكرول جوّاه (الافتراضي في الصفحات).
  /// false: الجدول بياخد طوله على قد سطوره، للاستخدام جوه صفحة بتسكرول.
  final bool fillHeight;

  /// كثافة أعلى: سطر أقصر، مناسب لشاشة الديسكتوب الواسعة.
  final bool dense;

  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.emptyState,
    this.fillHeight = true,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (rows.isEmpty) {
      return emptyState ?? const SizedBox.shrink();
    }
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          decoration: BoxDecoration(
            // هيدر رمادي محايد: الأخضر محجوز للأكشن الأساسي.
            color: theme.colorScheme.onSurface.withValues(alpha: 0.045),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              for (final column in columns)
                Expanded(
                  flex: column.flex,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s2,
                    ),
                    child: Text(
                      column.label,
                      textAlign: column.align,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s1),
        if (fillHeight) Expanded(child: _body(context)) else _body(context),
      ],
    );
  }

  Widget _body(BuildContext context) {
    if (!fillHeight) {
      // مفيش سكرول داخلي: الصفحة اللي حواليه هي اللي بتسكرول.
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) _divider(context),
            _row(context, i),
          ],
        ],
      );
    }
    return ListView.separated(
      itemCount: rows.length,
      separatorBuilder: (_, __) => _divider(context),
      itemBuilder: (context, index) => _row(context, index),
    );
  }

  Widget _divider(BuildContext context) =>
      Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant);

  Widget _row(BuildContext context, int index) {
    final theme = Theme.of(context);
    final row = rows[index];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        hoverColor: theme.colorScheme.primary.withValues(alpha: 0.05),
        focusColor: theme.colorScheme.primary.withValues(alpha: 0.08),
        mouseCursor: onRowTap == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onTap: onRowTap == null ? null : () => onRowTap!(index),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: dense ? AppSpacing.s2 : AppSpacing.s3,
          ),
          child: Row(
            children: [
              for (var i = 0; i < columns.length; i++)
                Expanded(
                  flex: columns[i].flex,
                  // الخلية محصورة في عرض العمود، فالنص الطويل بيتقصّر مش بيتداخل.
                  child: ClipRect(
                    child: Align(
                      alignment: columns[i].align == TextAlign.end
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s2,
                        ),
                        child: i < row.length
                            ? row[i]
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
