import 'package:material_ui/material_ui.dart';

/// نفس لوحة «أخضر بسيط» ونفس مقياس الخطوط اللي في بسيط، عشان البرنامج
/// يبان امتداد للبرنامج اللي المحل شايفه، مش برنامج تاني.
abstract class AppColors {
  static const Color primary = Color(0xFF0B5C3B);
  static const Color primaryContainer = Color(0xFF12744C);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFFECFDF5);
  static const Color background = Color(0xFFF6F7F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF0E1712);
  static const Color onSurfaceVariant = Color(0xFF5B6862);
  static const Color surfaceContainerLow = Color(0xFFF0F2EE);
  static const Color surfaceContainer = Color(0xFFE8EBE6);
  static const Color borderSecondary = Color(0xFFE3E7E1);
  static const Color borderTertiary = Color(0xFFEFF2ED);
  static const Color error = Color(0xFF991B1B);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFF59E0B);
}

abstract class AppType {
  static const String fontFamily = 'IBM Plex Sans Arabic';

  // نفس الدرجات الأربع: ٢٨ للمبلغ، ٢٠ للعنوان، ١٥ للنص، ١٢ للتسميات.
  static const double display = 28.0;
  static const double headline = 20.0;
  static const double body = 15.0;
  static const double label = 12.0;

  static const double lineDisplay = 34.0;
  static const double lineHeadline = 26.0;
  static const double lineBody = 22.0;
  static const double lineLabel = 17.0;
}

abstract class AppSpacing {
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s5 = 20.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;
  static const double s12 = 48.0;
}

abstract class AppRadius {
  static const double md = 8.0;
  static const double lg = 12.0;
}

ThemeData buildActivationTheme() {
  const base = TextStyle(
    fontFamily: AppType.fontFamily,
    color: AppColors.onSurface,
  );

  TextStyle style(double size, double height, FontWeight weight) =>
      base.copyWith(fontSize: size, height: height / size, fontWeight: weight);

  final textTheme = TextTheme(
    displayLarge: style(AppType.display, AppType.lineDisplay, FontWeight.w700),
    displayMedium: style(AppType.display, AppType.lineDisplay, FontWeight.w700),
    displaySmall: style(AppType.display, AppType.lineDisplay, FontWeight.w700),
    headlineLarge: style(
      AppType.headline,
      AppType.lineHeadline,
      FontWeight.w700,
    ),
    headlineMedium: style(
      AppType.headline,
      AppType.lineHeadline,
      FontWeight.w600,
    ),
    headlineSmall: style(
      AppType.headline,
      AppType.lineHeadline,
      FontWeight.w600,
    ),
    titleLarge: style(AppType.body, AppType.lineBody, FontWeight.w600),
    titleMedium: style(AppType.body, AppType.lineBody, FontWeight.w500),
    titleSmall: style(AppType.body, AppType.lineBody, FontWeight.w500),
    bodyLarge: style(AppType.body, AppType.lineBody, FontWeight.w400),
    bodyMedium: style(AppType.body, AppType.lineBody, FontWeight.w400),
    bodySmall: style(AppType.label, AppType.lineLabel, FontWeight.w400),
    labelLarge: style(AppType.body, AppType.lineBody, FontWeight.w500),
    labelMedium: style(AppType.label, AppType.lineLabel, FontWeight.w500),
    labelSmall: style(AppType.label, AppType.lineLabel, FontWeight.w400),
  );

  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    borderSide: const BorderSide(color: AppColors.borderTertiary),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: AppType.fontFamily,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.primary,
      onSecondary: AppColors.onPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
      onSurfaceVariant: AppColors.onSurfaceVariant,
      surfaceContainerLow: AppColors.surfaceContainerLow,
      surfaceContainer: AppColors.surfaceContainer,
      surfaceContainerHigh: AppColors.surfaceContainer,
      surfaceContainerHighest: AppColors.surfaceContainer,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.error,
      outline: AppColors.borderSecondary,
      outlineVariant: AppColors.borderTertiary,
    ),
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: AppType.fontFamily,
        fontSize: AppType.headline,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: 18,
      ),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      focusedErrorBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      hintStyle: const TextStyle(
        fontFamily: AppType.fontFamily,
        color: AppColors.onSurfaceVariant,
        fontSize: AppType.body,
      ),
      errorStyle: const TextStyle(
        fontFamily: AppType.fontFamily,
        color: AppColors.error,
        fontSize: AppType.label,
        height: 1.5,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.surfaceContainer,
        disabledForegroundColor: AppColors.onSurfaceVariant,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        textStyle: const TextStyle(
          fontFamily: AppType.fontFamily,
          fontSize: AppType.body,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.borderSecondary),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        textStyle: const TextStyle(
          fontFamily: AppType.fontFamily,
          fontSize: AppType.body,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.onSurfaceVariant,
        textStyle: const TextStyle(
          fontFamily: AppType.fontFamily,
          fontSize: AppType.label,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.onSurface,
      contentTextStyle: TextStyle(
        fontFamily: AppType.fontFamily,
        fontSize: AppType.body,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
