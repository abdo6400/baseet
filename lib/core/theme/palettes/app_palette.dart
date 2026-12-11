import 'package:material_ui/material_ui.dart';

/// لوحة ألوان كاملة للتطبيق: كل لون بيستخدمه التطبيق + الخط العربي.
/// اللوحات دي هي اللي المستخدم بيختار منها في الإعدادات، والتغيير فوري.
///
/// كل لوحة مبنية على نفس المنطق: حبر غامق للعلامة والتنقّل، ورقة دافية
/// للخلفية، سطر شعري رفيع بين الحاجات، ولون واحد دافي للفلوس (tertiary).
/// يعني الشكل واحد مهما اختار، واللي بيتغير هو المزاج بس.
class AppPalette {
  const AppPalette({
    required this.id,
    required this.label,
    required this.feel,
    required this.arabicFontFamily,
    required this.primary,
    required this.primaryContainer,
    required this.onPrimary,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.onSecondary,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.tertiaryContainer,
    required this.onTertiary,
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.borderPrimary,
    required this.borderSecondary,
    required this.borderTertiary,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.success,
    required this.warning,
  });

  final String id;
  final String label;
  final String feel;
  final String arabicFontFamily;

  final Color primary;
  final Color primaryContainer;
  final Color onPrimary;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color secondaryContainer;
  final Color onSecondary;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color tertiaryContainer;
  final Color onTertiary;
  final Color background;
  final Color onBackground;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color borderPrimary;
  final Color borderSecondary;
  final Color borderTertiary;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color success;
  final Color warning;
}

/// كل اللوحات المتاحة. أول واحدة هي الافتراضية.
class AppPalettes {
  const AppPalettes._();

  /// الافتراضية: حبر كحلي على ورق دافي، والفلوس بلون طوبي.
  static const AppPalette navy = AppPalette(
    id: 'navy',
    label: 'كحلي + طوبي',
    feel: 'حبر كحلي على ورق دافي، والفلوس بلون طوبي — هادي وواضح',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF15263B),
    primaryContainer: Color(0xFF22384F),
    onPrimary: Color(0xFFFBF8F2),
    onPrimaryContainer: Color(0xFFE7EDF4),
    secondary: Color(0xFFA5382A),
    secondaryContainer: Color(0xFF8C2C20),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFBE7E3),
    tertiary: Color(0xFFC2541F),
    tertiaryContainer: Color(0xFFE0722F),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF2EFE7),
    onBackground: Color(0xFF121A24),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF121A24),
    onSurfaceVariant: Color(0xFF5C6675),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFAF8F2),
    surfaceContainer: Color(0xFFF0ECE2),
    surfaceContainerHigh: Color(0xFFE7E2D5),
    surfaceContainerHighest: Color(0xFFDCD6C7),
    borderPrimary: Color(0xFF33445C),
    borderSecondary: Color(0xFFE1DBCE),
    borderTertiary: Color(0xFFEDE8DD),
    error: Color(0xFFA5382A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8E3DF),
    success: Color(0xFF2A7355),
    warning: Color(0xFFB0761C),
  );

  static const AppPalette emerald = AppPalette(
    id: 'emerald',
    label: 'زيتوني + نحاسي',
    feel: 'أخضر غامق هادي مع نحاسي دافي — ريفي ومرتاح للعين',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF0F3D31),
    primaryContainer: Color(0xFF17564A),
    onPrimary: Color(0xFFF7FAF7),
    onPrimaryContainer: Color(0xFFDCEFE7),
    secondary: Color(0xFFA5382A),
    secondaryContainer: Color(0xFF8C2C20),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFBE7E3),
    tertiary: Color(0xFFB4712A),
    tertiaryContainer: Color(0xFFD08B3C),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF1EFE6),
    onBackground: Color(0xFF101C19),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF101C19),
    onSurfaceVariant: Color(0xFF56645F),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF7F6EF),
    surfaceContainer: Color(0xFFEDEBE0),
    surfaceContainerHigh: Color(0xFFE3E0D2),
    surfaceContainerHighest: Color(0xFFD8D4C3),
    borderPrimary: Color(0xFF2F4A43),
    borderSecondary: Color(0xFFDFDCCD),
    borderTertiary: Color(0xFFECE9DC),
    error: Color(0xFFA5382A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8E3DF),
    success: Color(0xFF2A7355),
    warning: Color(0xFFB0761C),
  );

  static const AppPalette ember = AppPalette(
    id: 'ember',
    label: 'فحمي + برتقالي',
    feel: 'فحمي غامق وبرتقالي دافي، تباين عالي وواضح من بعيد',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF1E1C19),
    primaryContainer: Color(0xFF33302B),
    onPrimary: Color(0xFFFBF7F1),
    onPrimaryContainer: Color(0xFFF3E5D4),
    secondary: Color(0xFFA5382A),
    secondaryContainer: Color(0xFF8C2C20),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFBE7E3),
    tertiary: Color(0xFFD2691E),
    tertiaryContainer: Color(0xFFE8873C),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF4F0E8),
    onBackground: Color(0xFF1A1714),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1A1714),
    onSurfaceVariant: Color(0xFF6B6156),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF6F1E7),
    surfaceContainer: Color(0xFFEDE6D9),
    surfaceContainerHigh: Color(0xFFE3DACB),
    surfaceContainerHighest: Color(0xFFD8CDBB),
    borderPrimary: Color(0xFF4A4239),
    borderSecondary: Color(0xFFE4DAC9),
    borderTertiary: Color(0xFFEFE7DA),
    error: Color(0xFFA5382A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8E3DF),
    success: Color(0xFF2A7355),
    warning: Color(0xFFB0761C),
  );

  static const AppPalette violet = AppPalette(
    id: 'violet',
    label: 'بنفسجي + زيتي',
    feel: 'بنفسجي غامق مع لمسة زيتي، جرافيكي وملفت',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF2E1A47),
    primaryContainer: Color(0xFF43295F),
    onPrimary: Color(0xFFFBF7FF),
    onPrimaryContainer: Color(0xFFEADFF7),
    secondary: Color(0xFFA5382A),
    secondaryContainer: Color(0xFF8C2C20),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFBE7E3),
    tertiary: Color(0xFF6B7F12),
    tertiaryContainer: Color(0xFF8A9F28),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF4F1F8),
    onBackground: Color(0xFF1B1226),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1B1226),
    onSurfaceVariant: Color(0xFF645A72),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF5F1FA),
    surfaceContainer: Color(0xFFEBE4F3),
    surfaceContainerHigh: Color(0xFFE0D6EC),
    surfaceContainerHighest: Color(0xFFD3C6E0),
    borderPrimary: Color(0xFF5B4A70),
    borderSecondary: Color(0xFFE2D9EC),
    borderTertiary: Color(0xFFEEE7F5),
    error: Color(0xFFA5382A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8E3DF),
    success: Color(0xFF2A7355),
    warning: Color(0xFFB0761C),
  );

  static const AppPalette royal = AppPalette(
    id: 'royal',
    label: 'أزرق ملكي + ذهبي',
    feel: 'أزرق ملكي غامق مع ذهبي مطفي، إحساس راقي وموثوق',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF1B2F63),
    primaryContainer: Color(0xFF26417F),
    onPrimary: Color(0xFFFBF9F4),
    onPrimaryContainer: Color(0xFFE2E9F9),
    secondary: Color(0xFFA5382A),
    secondaryContainer: Color(0xFF8C2C20),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFBE7E3),
    tertiary: Color(0xFF9A6B12),
    tertiaryContainer: Color(0xFFC08F2A),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF2F2F6),
    onBackground: Color(0xFF111A2E),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF111A2E),
    onSurfaceVariant: Color(0xFF5A6478),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF6F6FA),
    surfaceContainer: Color(0xFFECEDF4),
    surfaceContainerHigh: Color(0xFFE1E3EE),
    surfaceContainerHighest: Color(0xFFD4D7E6),
    borderPrimary: Color(0xFF33456E),
    borderSecondary: Color(0xFFDFE3F0),
    borderTertiary: Color(0xFFEBEEF6),
    error: Color(0xFFA5382A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8E3DF),
    success: Color(0xFF2A7355),
    warning: Color(0xFFB0761C),
  );

  static const List<AppPalette> all = [navy, emerald, ember, violet, royal];

  static AppPalette byId(String? id) {
    for (final palette in all) {
      if (palette.id == id) return palette;
    }
    return navy;
  }
}

/// اللوحة الشغالة دلوقتي. الثيم بيقرأ منها كل لون، فلما تتغير
/// ونعيد بناء التطبيق كل الشاشات بتاخد اللوحة الجديدة.
abstract class ActivePalette {
  static AppPalette value = AppPalettes.navy;
}
