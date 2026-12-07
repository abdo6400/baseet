import 'package:material_ui/material_ui.dart';

/// نقطة الفصل الوحيدة بين الموبايل والديسكتوب.
/// 900 وأكثر = شِل الديسكتوب (شريط تنقّل جانبي + حوارات)، وأقل = الموبايل زي ما هو.
abstract class AppBreakpoints {
  static const double desktop = 900;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktop;
}
