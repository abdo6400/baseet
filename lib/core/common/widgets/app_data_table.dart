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

  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.emptyState,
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
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.10),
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
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant,
            ),
            itemBuilder: (context, index) {
              final row = rows[index];
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  hoverColor: theme.colorScheme.primary.withValues(
                    alpha: 0.05,
                  ),
                  focusColor: theme.colorScheme.primary.withValues(
                    alpha: 0.08,
                  ),
                  mouseCursor: onRowTap == null
                      ? SystemMouseCursors.basic
                      : SystemMouseCursors.click,
                  onTap: onRowTap == null ? null : () => onRowTap!(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s4,
                      vertical: AppSpacing.s3,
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
            },
          ),
        ),
      ],
    );
  }
}
