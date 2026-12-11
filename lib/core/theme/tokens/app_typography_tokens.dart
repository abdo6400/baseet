import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/palettes/app_palette.dart';

abstract class AppTypographyTokens {
  // الخط العربي بييجي من اللوحة المختارة (IBM Plex Sans Arabic).
  static String get arabicFontFamily => ActivePalette.value.arabicFontFamily;
  static const String englishFontFamily = 'Inter';

  /// خط العناوين والأرقام الكبيرة. هندسي وقوي، وبيقرا كعلامة مش كنص.
  /// (Alexandria — خط مصري، وبيشيل عربي ولاتيني بنفس الوزن.)
  static const String displayFontFamily = 'Alexandria';

  // Weights
  static const FontWeight weightRegular = FontWeight.w400;
  static const FontWeight weightMedium = FontWeight.w500;
  static const FontWeight weightSemibold = FontWeight.w600;
  static const FontWeight weightBold = FontWeight.w700;

  // المقياس: سبع درجات بس. العناوين بخط Alexandria، والنص والجداول
  // بخط النص. أي درجة زيادة بتخلي الشاشة تبان كتلة واحدة من غير هرمية.
  static const double displayLarge = 30.0;
  static const double displayMedium = 24.0;
  static const double displaySmall = 20.0;

  static const double headlineLarge = 19.0;
  static const double headlineMedium = 17.0;
  static const double headlineSmall = 15.5;

  static const double titleLarge = 16.0;
  static const double titleMedium = 14.5;
  static const double titleSmall = 13.0;

  static const double bodyLarge = 15.0;
  static const double bodyMedium = 14.0;
  static const double bodySmall = 12.5;

  static const double labelLarge = 14.0;
  static const double labelMedium = 12.0;
  static const double labelSmall = 11.0;

  // الأرقام: تلات درجات، كلها بخط العرض وبأرقام ثابتة العرض عشان
  // الأعمدة تقف تحت بعضها.
  static const double moneyXl = 34.0;
  static const double moneyLg = 22.0;
  static const double moneyMd = 16.0;

  // Line Heights
  static const double lineDisplayLarge = 40.0;
  static const double lineDisplayMedium = 32.0;
  static const double lineDisplaySmall = 27.0;

  static const double lineHeadlineLarge = 28.0;
  static const double lineHeadlineMedium = 26.0;
  static const double lineHeadlineSmall = 24.0;

  static const double lineTitleLarge = 24.0;
  static const double lineTitleMedium = 22.0;
  static const double lineTitleSmall = 20.0;

  static const double lineBodyLarge = 24.0;
  static const double lineBodyMedium = 22.0;
  static const double lineBodySmall = 19.0;

  static const double lineLabelLarge = 20.0;
  static const double lineLabelMedium = 18.0;
  static const double lineLabelSmall = 16.0;

  static const double lineMoneyXl = 44.0;
  static const double lineMoneyLg = 30.0;
  static const double lineMoneyMd = 24.0;
}
