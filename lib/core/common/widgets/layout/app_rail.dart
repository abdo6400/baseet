import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// صف واحد في الشريط الجانبي.
class AppRailEntry {
  const AppRailEntry({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
}

/// الشريط الجانبي للشاشات العريضة (ويندوز).
///
/// ده مش لستة أيقونات: علامة المتجر فوق، وجهات الشغل الأساسية في النص،
/// والإعدادات والنسخ الاحتياطي مثبتين تحت عشان الشريط يتقري عمود واحد.
/// وكل صف بيتعامل مع الماوس والكيبورد زي أي برنامج ويندوز: هوفر رمادي
/// هادي، وحلقة تركيز واضحة، والأسهم بتتنقل وEnter بيفتح.
class AppRail extends StatefulWidget {
  const AppRail({super.key, required this.main, required this.bottom});

  /// وجهات الشغل الأساسية (فوق).
  final List<AppRailEntry> main;

  /// الحاجات الإدارية المثبتة تحت.
  final List<AppRailEntry> bottom;

  static const double width = 240;

  @override
  State<AppRail> createState() => _AppRailState();
}

class _AppRailState extends State<AppRail> {
  late List<FocusNode> _nodes = _buildNodes();

  List<FocusNode> _buildNodes() => List.generate(
        widget.main.length + widget.bottom.length,
        (i) => FocusNode(debugLabel: 'app-rail-$i'),
      );

  @override
  void didUpdateWidget(covariant AppRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = widget.main.length + widget.bottom.length;
    if (count != _nodes.length) {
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

  void _focusIndex(int index) {
    if (index < 0 || index >= _nodes.length) return;
    _nodes[index].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hairline = BorderSide(color: scheme.outlineVariant, width: 1);
    var index = 0;

    Widget rowFor(AppRailEntry entry) {
      final at = index++;
      return _RailRow(
        entry: entry,
        focusNode: _nodes[at],
        onUp: () => _focusIndex(at - 1),
        onDown: () => _focusIndex(at + 1),
        onFirst: () => _focusIndex(0),
        onLast: () => _focusIndex(_nodes.length - 1),
      );
    }

    return Container(
      width: AppRail.width,
      color: scheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.s3),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: _RailBrand(),
          ),
          const SizedBox(height: AppSpacing.s3),
          Divider(height: 1, thickness: 1, color: hairline.color),
          const SizedBox(height: AppSpacing.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final entry in widget.main) rowFor(entry)],
            ),
          ),
          // المساحة الفاضية مقصودة: هي اللي بتخلي الشريط عمود واحد
          // والتنقل الأساسي فوق والحاجات الإدارية تحت.
          const Spacer(),
          Divider(height: 1, thickness: 1, color: hairline.color),
          const SizedBox(height: AppSpacing.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final entry in widget.bottom) rowFor(entry)],
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
        ],
      ),
    );
  }
}

/// علامة المتجر: مربع أخضر بحرف أبيض، وجنبه الاسم ووصفه.
class _RailBrand extends StatelessWidget {
  const _RailBrand();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.storefront_outlined,
              size: 22, color: scheme.onPrimary),
        ),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'app_name'.lang,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                'simple.store_admin'.lang,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RailMoveIntent extends Intent {
  const _RailMoveIntent(this.delta);
  final int delta;
}

class _RailEdgeIntent extends Intent {
  const _RailEdgeIntent(this.first);
  final bool first;
}

/// صف واحد: الأيقونة في أول الصف (يمين في العربي) والنص جنبها.
class _RailRow extends StatefulWidget {
  const _RailRow({
    required this.entry,
    required this.focusNode,
    required this.onUp,
    required this.onDown,
    required this.onFirst,
    required this.onLast,
  });

  final AppRailEntry entry;
  final FocusNode focusNode;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onFirst;
  final VoidCallback onLast;

  @override
  State<_RailRow> createState() => _RailRowState();
}

class _RailRowState extends State<_RailRow> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final entry = widget.entry;
    final selected = entry.selected;

    // الصف المختار أخضر ثابت. الهوفر رمادي هادي ومابيغيّرش لون النص،
    // والتركيز حلقة واضحة حوالين الصف عشان تبان حتى وهو أخضر.
    // الصف الأخضر بيفضل أخضر وقت الهوفر، بس بيغمق شوية بدل ما يترمي
    // عليه رمادي، عشان يفضل مفهوم إنه هو الصفحة اللي انت فيها.
    final fill = selected
        ? (_hovered
            ? Color.alphaBlend(
                Colors.black.withValues(alpha: 0.08), scheme.primary)
            : scheme.primary)
        : _hovered
            ? scheme.onSurface.withValues(alpha: 0.05)
            : Colors.transparent;
    final ring = _focused ? scheme.primary : Colors.transparent;
    final labelColor = selected ? scheme.onPrimary : scheme.onSurface;
    final iconColor = selected ? scheme.onPrimary : scheme.onSurfaceVariant;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowUp): _RailMoveIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _RailMoveIntent(1),
          SingleActivator(LogicalKeyboardKey.home): _RailEdgeIntent(true),
          SingleActivator(LogicalKeyboardKey.end): _RailEdgeIntent(false),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          _RailMoveIntent: CallbackAction<_RailMoveIntent>(
            onInvoke: (intent) {
              if (intent.delta < 0) {
                widget.onUp();
              } else {
                widget.onDown();
              }
              return null;
            },
          ),
          _RailEdgeIntent: CallbackAction<_RailEdgeIntent>(
            onInvoke: (intent) {
              if (intent.first) {
                widget.onFirst();
              } else {
                widget.onLast();
              }
              return null;
            },
          ),
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              entry.onTap();
              return null;
            },
          ),
        },
        // حلقة التركيز بتتبع مين واخد التركيز فعلًا، مش وضع الإضاءة،
        // عشان Tab مايضيّعش الحلقة لو الماوس اتحرك قبلها.
        onFocusChange: (value) {
          if (_focused != value) setState(() => _focused = value);
        },
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: entry.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ring, width: 2),
                ),
                child: Container(
                  height: 40,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(entry.icon, size: 20, color: iconColor),
                      const SizedBox(width: AppSpacing.s3),
                      Expanded(
                        child: Text(
                          entry.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.start,
                          style: text.bodyMedium?.copyWith(
                            fontSize: 15,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: labelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
