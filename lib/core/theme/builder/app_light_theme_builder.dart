import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/builder/app_theme_builder.dart';

/// الوضع الفاتح: نفس نظام التصميم، ألوان النهار.
ThemeData buildAppLightTheme({String? fontFamily, Locale? locale}) =>
    buildAppTheme(dark: false, fontFamily: fontFamily, locale: locale);
