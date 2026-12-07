import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/palettes/app_palette.dart';

abstract class AppTypographyTokens {
  // الخط العربي بييجي من اللوحة المختارة (IBM Plex / Almarai / Tajawal).
  static String get arabicFontFamily => ActivePalette.value.arabicFontFamily;
  static const String englishFontFamily = 'Inter';

  // Weights
  static const FontWeight weightRegular = FontWeight.w400;
  static const FontWeight weightMedium = FontWeight.w500;
  static const FontWeight weightSemibold = FontWeight.w600;
  static const FontWeight weightBold = FontWeight.w700;

  // مقياس واحد بأربع درجات بس: 28 للمبلغ، 20 لعنوان قسم، 15 للنص
  // وخلايا الجداول، 12 للتسميات والنص الهادي. أي درجة زيادة بتخلي
  // الصفحة تبان كتلة واحدة من غير هرمية.
  static const double displayLarge = 28.0;
  static const double displayMedium = 28.0;
  static const double displaySmall = 28.0;

  static const double headlineLarge = 20.0;
  static const double headlineMedium = 20.0;
  static const double headlineSmall = 20.0;

  static const double titleLarge = 15.0;
  static const double titleMedium = 15.0;
  static const double titleSmall = 15.0;

  static const double bodyLarge = 15.0;
  static const double bodyMedium = 15.0;
  static const double bodySmall = 12.0;

  static const double labelLarge = 15.0;
  static const double labelMedium = 12.0;
  static const double labelSmall = 12.0;

  // Line Heights
  static const double lineDisplayLarge = 34.0;
  static const double lineDisplayMedium = 34.0;
  static const double lineDisplaySmall = 34.0;

  static const double lineHeadlineLarge = 26.0;
  static const double lineHeadlineMedium = 26.0;
  static const double lineHeadlineSmall = 26.0;

  static const double lineBodyLarge = 22.0;
  static const double lineBodyMedium = 22.0;
  static const double lineBodySmall = 17.0;
}
