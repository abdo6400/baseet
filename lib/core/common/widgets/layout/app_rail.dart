import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';

/// صف واحد في الشريط الجانبي.
class AppRailEntry {
  const AppRailEntry({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
    this.badge,
  });

  final String label;
  final dynamic icon;
  final VoidCallback onTap;
  final bool selected;

  /// رقم صغير على جنب الصف (مثلاً عدد التنبيهات).
  final int? badge;
}

/// مجموعة صفوف تحت عنوان صغير.
class AppRailSection {
  const AppRailSection({this.title, required this.entries});

  final String? title;
  final List<AppRailEntry> entries;
}

/// الشريط الجانبي للديسكتوب.
///
/// ده مش لستة أيقونات: علامة البرنامج فوق، والشغل مقسوم مجموعات
/// بعناوين صغيرة، والحاجات الإدارية مثبتة تحت. الشريط نفسه بلون الحبر
/// عشان يبان كعمود واحد ثابت، والمحتوى جنبه على الورق.
class AppRail extends StatefulWidget {
  const AppRail({
    super.key,
    required this.sections,
    required this.footer,
    this.header,
  });

  final List<AppRailSection> sections;
  final List<AppRailEntry> footer;
  final Widget? header;

  static const double width = 244;

  @override
  State<AppRail> createState() => _AppRailState();
}

class _AppRailState extends State<AppRail> {
  late List<FocusNode> _nodes = _buildNodes();

  List<FocusNode> _buildNodes() {
    final count = _entryCount;
    return List.generate(count, (i) => FocusNode(debugLabel: 'rail-$i'));
  }

  int get _entryCount =>
      widget.sections.fold<int>(0, (sum, s) => sum + s.entries.length) +
      widget.footer.length;

  @override
  void didUpdateWidget(covariant AppRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_entryCount != _nodes.length) {
      for (final node in _nodes) {
        node.dispose();
      }
      _nodes = _buildNodes();
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _moveFocus(int index) {
    if (index < 0 || index >= _nodes.length) return;
    _nodes[index].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onPrimary;
    final muted = ink.withValues(alpha: 0.56);

    var index = 0;
    Widget buildEntry(AppRailEntry entry) {
      final i = index++;
      return _RailRow(
        entry: entry,
        focusNode: _nodes[i],
        ink: ink,
        muted: muted,
        accent: scheme.tertiary,
        onArrow: _moveFocus,
        index: i,
        count: _nodes.length,
      );
    }

    return Container(
      width: AppRail.width,
      color: scheme.primary,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s4,
                AppSpacing.s4,
                AppSpacing.s4,
                AppSpacing.s5,
              ),
              child: widget.header,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s2,
                ),
                children: [
                  for (final section in widget.sections) ...[
                    if (section.title != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s3,
                          AppSpacing.s4,
                          AppSpacing.s3,
                          AppSpacing.s1,
                        ),
                        child: Text(
                          section.title!,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: muted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    for (final entry in section.entries) buildEntry(entry),
                  ],
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Color(0x1AFFFFFF)),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s2,
                vertical: AppSpacing.s2,
              ),
              child: Column(
                children: [for (final entry in widget.footer) buildEntry(entry)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailRow extends StatefulWidget {
  const _RailRow({
    required this.entry,
    required this.focusNode,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.onArrow,
    required this.index,
    required this.count,
  });

  final AppRailEntry entry;
  final FocusNode focusNode;
  final Color ink;
  final Color muted;
  final Color accent;
  final void Function(int) onArrow;
  final int index;
  final int count;

  @override
  State<_RailRow> createState() => _RailRowState();
}

class _RailRowState extends State<_RailRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final selected = entry.selected;
    final foreground = selected ? widget.ink : widget.muted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Focus(
        focusNode: widget.focusNode,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
            return KeyEventResult.ignored;
          }
          final key = event.logicalKey;
          // في RTL: السهم لفوق/تحت بيتنقل بين الصفوف، وEnter بيفتح.
          if (key == LogicalKeyboardKey.arrowDown) {
            widget.onArrow(widget.index + 1);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.arrowUp) {
            widget.onArrow(widget.index - 1);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.space) {
            entry.onTap();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Builder(
          builder: (context) {
            final focused = Focus.of(context).hasFocus;
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                onTap: entry.onTap,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.10)
                        : _hovered
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: focused
                        ? Border.all(color: widget.accent, width: 1.4)
                        : null,
                  ),
                  child: Stack(
                    children: [
                      if (selected)
                        PositionedDirectional(
                          start: 0,
                          top: 8,
                          bottom: 8,
                          child: Container(
                            width: 3,
                            decoration: BoxDecoration(
                              color: widget.accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s3,
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              entry.icon,
                              size: 20,
                              color: foreground,
                              weight: selected ? 1.12 : 1,
                            ),
                            const SizedBox(width: AppSpacing.s3),
                            Expanded(
                              child: Text(
                                entry.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.fontFamily,
                                  fontSize: 13.5,
                                  height: 1.2,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: foreground,
                                ),
                              ),
                            ),
                            if (entry.badge != null && entry.badge! > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: widget.accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${entry.badge}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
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
    );
  }
}
