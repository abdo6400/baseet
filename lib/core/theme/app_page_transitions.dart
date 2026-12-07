import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/app_motion.dart';

/// انتقال الشاشات: ظهور مع رفعة صغيرة من تحت، بدل السلايد الأفقي الافتراضي.
/// نفس الحركة على الموبايل وويندوز عشان الإحساس يبقى واحد.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.ease,
      reverseCurve: Curves.easeIn,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
