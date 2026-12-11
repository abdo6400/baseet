import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/builder/app_theme_builder.dart';

/// الوضع الليلي: نفس نظام التصميم، ألوان الليل.
ThemeData buildAppDarkTheme({String? fontFamily, Locale? locale}) =>
    buildAppTheme(dark: true, fontFamily: fontFamily, locale: locale);
