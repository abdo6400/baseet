import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';

/// بناء مقياس النص مرة واحدة: العناوين والأرقام الكبيرة بخط العرض
/// (Alexandria)، والنص والجداول بخط النص (IBM Plex Sans Arabic أو Inter).
TextTheme buildAppTextTheme({
  required Color defaultColor,
  String? fontFamily,
  Locale? locale,
}) {
  final bodyFont = fontFamily ??
      (locale?.languageCode == 'ar'
          ? AppTypographyTokens.arabicFontFamily
          : AppTypographyTokens.englishFontFamily);
  const displayFont = AppTypographyTokens.displayFontFamily;

  TextStyle display(
    double size,
    double line,
    FontWeight weight, {
    Color? color,
  }) =>
      TextStyle(
        fontFamily: displayFont,
        fontSize: size,
        fontWeight: weight,
        color: color ?? defaultColor,
        height: line / size,
        letterSpacing: 0,
      );

  TextStyle text(
    double size,
    double line,
    FontWeight weight, {
    Color? color,
  }) =>
      TextStyle(
        fontFamily: bodyFont,
        fontSize: size,
        fontWeight: weight,
        color: color ?? defaultColor,
        height: line / size,
        letterSpacing: 0,
      );

  return TextTheme(
    displayLarge: display(
      AppTypographyTokens.displayLarge,
      AppTypographyTokens.lineDisplayLarge,
      AppTypographyTokens.weightBold,
    ),
    displayMedium: display(
      AppTypographyTokens.displayMedium,
      AppTypographyTokens.lineDisplayMedium,
      AppTypographyTokens.weightBold,
    ),
    displaySmall: display(
      AppTypographyTokens.displaySmall,
      AppTypographyTokens.lineDisplaySmall,
      AppTypographyTokens.weightBold,
    ),
    headlineLarge: display(
      AppTypographyTokens.headlineLarge,
      AppTypographyTokens.lineHeadlineLarge,
      AppTypographyTokens.weightBold,
    ),
    headlineMedium: display(
      AppTypographyTokens.headlineMedium,
      AppTypographyTokens.lineHeadlineMedium,
      AppTypographyTokens.weightSemibold,
    ),
    headlineSmall: display(
      AppTypographyTokens.headlineSmall,
      AppTypographyTokens.lineHeadlineSmall,
      AppTypographyTokens.weightSemibold,
    ),
    titleLarge: text(
      AppTypographyTokens.titleLarge,
      AppTypographyTokens.lineTitleLarge,
      AppTypographyTokens.weightSemibold,
    ),
    titleMedium: text(
      AppTypographyTokens.titleMedium,
      AppTypographyTokens.lineTitleMedium,
      AppTypographyTokens.weightSemibold,
    ),
    titleSmall: text(
      AppTypographyTokens.titleSmall,
      AppTypographyTokens.lineTitleSmall,
      AppTypographyTokens.weightSemibold,
    ),
    bodyLarge: text(
      AppTypographyTokens.bodyLarge,
      AppTypographyTokens.lineBodyLarge,
      AppTypographyTokens.weightRegular,
    ),
    bodyMedium: text(
      AppTypographyTokens.bodyMedium,
      AppTypographyTokens.lineBodyMedium,
      AppTypographyTokens.weightRegular,
    ),
    bodySmall: text(
      AppTypographyTokens.bodySmall,
      AppTypographyTokens.lineBodySmall,
      AppTypographyTokens.weightRegular,
      color: defaultColor.withValues(alpha: 0.72),
    ),
    labelLarge: text(
      AppTypographyTokens.labelLarge,
      AppTypographyTokens.lineLabelLarge,
      AppTypographyTokens.weightSemibold,
    ),
    labelMedium: text(
      AppTypographyTokens.labelMedium,
      AppTypographyTokens.lineLabelMedium,
      AppTypographyTokens.weightMedium,
    ),
    labelSmall: text(
      AppTypographyTokens.labelSmall,
      AppTypographyTokens.lineLabelSmall,
      AppTypographyTokens.weightMedium,
      color: defaultColor.withValues(alpha: 0.66),
    ),
  );
}
