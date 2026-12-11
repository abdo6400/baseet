import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/palettes/app_palette.dart';

/// ألوان الوضع الفاتح، بتتقرأ من اللوحة اللي المستخدم اختارها.
/// getters مش const عشان اللوحة تتغير والتطبيق يتبني تاني بنفس الكود.
abstract class AppLightSemanticTokens {
  static Color get primary => ActivePalette.value.primary;
  static Color get primaryContainer => ActivePalette.value.primaryContainer;
  static Color get onPrimary => ActivePalette.value.onPrimary;
  static Color get onPrimaryContainer => ActivePalette.value.onPrimaryContainer;
  static Color get secondary => ActivePalette.value.secondary;
  static Color get secondaryContainer => ActivePalette.value.secondaryContainer;
  static Color get onSecondary => ActivePalette.value.onSecondary;
  static Color get onSecondaryContainer =>
      ActivePalette.value.onSecondaryContainer;
  static Color get tertiary => ActivePalette.value.tertiary;
  static Color get tertiaryContainer => ActivePalette.value.tertiaryContainer;
  static Color get onTertiary => ActivePalette.value.onTertiary;
  static Color get background => ActivePalette.value.background;
  static Color get onBackground => ActivePalette.value.onBackground;
  static Color get surface => ActivePalette.value.surface;
  static Color get onSurface => ActivePalette.value.onSurface;
  static Color get onSurfaceVariant => ActivePalette.value.onSurfaceVariant;
  static Color get surfaceContainerLowest =>
      ActivePalette.value.surfaceContainerLowest;
  static Color get surfaceContainerLow =>
      ActivePalette.value.surfaceContainerLow;
  static Color get surfaceContainer => ActivePalette.value.surfaceContainer;
  static Color get surfaceContainerHigh =>
      ActivePalette.value.surfaceContainerHigh;
  static Color get surfaceContainerHighest =>
      ActivePalette.value.surfaceContainerHighest;
  static Color get borderPrimary => ActivePalette.value.borderPrimary;
  static Color get borderSecondary => ActivePalette.value.borderSecondary;
  static Color get borderTertiary => ActivePalette.value.borderTertiary;
  static Color get error => ActivePalette.value.error;
  static Color get onError => ActivePalette.value.onError;
  static Color get errorContainer => ActivePalette.value.errorContainer;
  static Color get success => ActivePalette.value.success;
  static Color get warning => ActivePalette.value.warning;
}

/// الوضع الليلي: نفس اللوحة، بس الحبر بيبقى فاتح والخلفية ليل.
/// العلامة نفسها بتبقى درجة أفتح من اللوحة عشان تقرا على الغامق.
abstract class AppDarkSemanticTokens {
  static Color get primary =>
      Color.lerp(ActivePalette.value.primary, Colors.white, 0.62)!;
  static Color get primaryContainer =>
      Color.lerp(ActivePalette.value.primary, Colors.white, 0.26)!;
  static const Color onPrimary = Color(0xFF0B1219);
  static const Color onPrimaryContainer = Color(0xFFEAF1F8);

  static Color get secondary =>
      Color.lerp(ActivePalette.value.secondary, Colors.white, 0.42)!;
  static Color get secondaryContainer =>
      Color.lerp(ActivePalette.value.secondary, Colors.black, 0.35)!;
  static const Color onSecondary = Color(0xFF1A0C09);
  static const Color onSecondaryContainer = Color(0xFFFBE7E3);

  static Color get tertiary =>
      Color.lerp(ActivePalette.value.tertiary, Colors.white, 0.22)!;
  static Color get tertiaryContainer =>
      Color.lerp(ActivePalette.value.tertiary, Colors.black, 0.30)!;
  static const Color onTertiary = Color(0xFF1A0F06);

  static const Color background = Color(0xFF0B1219);
  static const Color onBackground = Color(0xFFE9EEF4);

  static const Color surface = Color(0xFF111A23);
  static const Color onSurface = Color(0xFFE9EEF4);
  static const Color onSurfaceVariant = Color(0xFF9AA6B4);

  static const Color surfaceContainerLowest = Color(0xFF0E161E);
  static const Color surfaceContainerLow = Color(0xFF16202A);
  static const Color surfaceContainer = Color(0xFF1D2935);
  static const Color surfaceContainerHigh = Color(0xFF24313E);
  static const Color surfaceContainerHighest = Color(0xFF2C3A49);

  static const Color borderPrimary = Color(0xFF3B4A5A);
  static const Color borderSecondary = Color(0xFF26323F);
  static const Color borderTertiary = Color(0xFF1B2530);

  static const Color error = Color(0xFFE57368);
  static const Color onError = Color(0xFF2A0E0B);
  static const Color errorContainer = Color(0xFF5A1F1A);

  static const Color success = Color(0xFF4FB08A);
  static const Color warning = Color(0xFFD8A34A);
}
