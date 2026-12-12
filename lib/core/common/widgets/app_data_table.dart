import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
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

/// جدول بيانات لكثافة الديسكتوب: هيدر ثابت بسطر واحد، سطور ٤٤ بكسل،
/// والصف كله بيتضغط. الموبايل بيفضل بالكروت، والجدول ده للشاشات الواسعة بس.
class AppDataTable extends StatelessWidget {
  final List<AppTableColumn> columns;
  final List<List<Widget>> rows;
  final void Function(int index)? onRowTap;
  final Widget? emptyState;

  /// true: الجدول بيملا الطول المتاح وبيعمل سكرول جوّاه (الافتراضي في الصفحات).
  /// false: الجدول بياخد طوله على قد سطوره، للاستخدام جوه صفحة بتسكرول.
  final bool fillHeight;

  /// كثافة أعلى: سطر أقصر، مناسب للشاشات الصغيرة على الديسكتوب.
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
    if (rows.isEmpty) {
      return emptyState ?? const SizedBox.shrink();
    }
    return Column(
      children: [
        _Header(columns: columns),
        if (fillHeight) Expanded(child: _body(context)) else _body(context),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final height = dense ? 42.0 : 48.0;
    if (!fillHeight) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows.length; i++)
            _Row(
              cells: rows[i],
              columns: columns,
              height: height,
              showDivider: i != rows.length - 1,
              onTap: onRowTap == null ? null : () => onRowTap!(i),
            ),
        ],
      );
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) => _Row(
        cells: rows[index],
        columns: columns,
        height: height,
        showDivider: index != rows.length - 1,
        onTap: onRowTap == null ? null : () => onRowTap!(index),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.columns});

  final List<AppTableColumn> columns;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          for (final column in columns)
            Expanded(
              flex: column.flex,
              child: Align(
                alignment: column.align == TextAlign.end
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    column.label,
                    textAlign: column.align,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.cells,
    required this.columns,
    required this.height,
    required this.showDivider,
    this.onTap,
  });

  final List<Widget> cells;
  final List<AppTableColumn> columns;
  final double height;
  final bool showDivider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        hoverColor: scheme.surfaceContainerLow,
        focusColor: scheme.surfaceContainer,
        mouseCursor:
            onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onTap: onTap,
        child: Container(
          // أقل ارتفاع للسطر، وبيطول لو الخلية فيها أكتر من سطر.
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(bottom: BorderSide(color: scheme.outlineVariant))
                : null,
          ),
          child: Row(
            children: [
              for (var i = 0; i < columns.length; i++)
                Expanded(
                  flex: columns[i].flex,
                  child: Align(
                    alignment: columns[i].align == TextAlign.end
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child:
                          i < cells.length ? cells[i] : const SizedBox.shrink(),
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

/// غلاف بسيط لصف إجراءات في آخر عمود بالجدول.
class TableRowActions extends StatelessWidget {
  const TableRowActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          children[i],
        ],
      ],
    );
  }
}

/// زر صغير جوه سطر الجدول.
class TableAction extends StatelessWidget {
  const TableAction({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color,
  });

  final dynamic icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: AppIcon(
              icon,
              size: 17,
              color: color ?? scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
