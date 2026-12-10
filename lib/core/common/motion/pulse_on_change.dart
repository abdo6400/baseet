import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/app_motion.dart';

/// بيكبّر الرقم لحظة ما قيمته تتغيّر ويرجّعها، عشان العين تلحق التغيير
/// (عدد السلة، الإجمالي) من غير ما نغيّر الشكل.
class PulseOnChange extends StatefulWidget {
  const PulseOnChange({
    super.key,
    required this.value,
    required this.child,
    this.scale = 1.18,
  });

  final Object? value;
  final Widget child;
  final double scale;

  @override
  State<PulseOnChange> createState() => _PulseOnChangeState();
}

class _PulseOnChangeState extends State<PulseOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: widget.scale,
      ).chain(CurveTween(curve: AppMotion.pop)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: widget.scale,
        end: 1,
      ).chain(CurveTween(curve: AppMotion.ease)),
      weight: 55,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(PulseOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
