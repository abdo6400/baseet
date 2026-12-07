import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/app_motion.dart';

/// دخول ناعم لأي عنصر جديد في قائمة (سطر اتضاف للسلة مثلًا):
/// شفافية + رفعة 8 بكسل، مرة واحدة بس عند أول رسم.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.normal,
      curve: AppMotion.ease,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
