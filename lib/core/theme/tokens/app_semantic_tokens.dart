import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/palettes/app_palette.dart';
import 'package:baseet/core/theme/tokens/app_primitive_tokens.dart';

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

abstract class AppDarkSemanticTokens {
  static const Color primary = AppPrimitiveTokens.emerald300;
  static const Color primaryContainer = AppPrimitiveTokens.emerald900;
  static const Color onPrimary = AppPrimitiveTokens.emerald950;
  static const Color onPrimaryContainer = AppPrimitiveTokens.emerald50;

  static const Color secondary = AppPrimitiveTokens.red400;
  static const Color secondaryContainer = AppPrimitiveTokens.red900;
  static const Color onSecondary = AppPrimitiveTokens.red950;
  static const Color onSecondaryContainer = AppPrimitiveTokens.red100;

  static const Color tertiary = AppPrimitiveTokens.amber400;
  static const Color tertiaryContainer = AppPrimitiveTokens.amber800;
  static const Color onTertiary = AppPrimitiveTokens.amber900;

  static const Color background = Color(0xFF0F172A);
  static const Color onBackground = Color(0xFFF1F5F9);

  static const Color surface = Color(0xFF1E293B);
  static const Color onSurface = Color(0xFFF1F5F9);
  static const Color onSurfaceVariant = Color(0xFF94A3B8);

  static const Color surfaceContainerLowest = Color(0xFF0F172A);
  static const Color surfaceContainerLow = Color(0xFF1E293B);
  static const Color surfaceContainer = Color(0xFF334155);
  static const Color surfaceContainerHigh = Color(0xFF475569);
  static const Color surfaceContainerHighest = Color(0xFF64748B);

  static const Color borderPrimary = Color(0xFF475569);
  static const Color borderSecondary = Color(0xFF334155);
  static const Color borderTertiary = Color(0xFF1E293B);

  static const Color error = AppPrimitiveTokens.red500;
  static const Color onError = AppPrimitiveTokens.baseWhite;
  static const Color errorContainer = AppPrimitiveTokens.red900;

  static const Color success = AppPrimitiveTokens.emerald400;
  static const Color warning = AppPrimitiveTokens.amber400;
}
