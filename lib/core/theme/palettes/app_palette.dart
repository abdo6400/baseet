import 'package:material_ui/material_ui.dart';

/// لوحة ألوان كاملة للتطبيق: كل لون بيستخدمه التطبيق + الخط العربي.
/// اللوحات دي هي اللي المستخدم بيختار منها في الإعدادات، والتغيير فوري.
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

  static const AppPalette emerald = AppPalette(
    id: 'emerald',
    label: 'أخضر بسيط',
    feel: 'أخضر غامق على أبيض دافي، هادي ومريح',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF0B5C3B),
    primaryContainer: Color(0xFF12744C),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryContainer: Color(0xFFECFDF5),
    secondary: Color(0xFF991B1B),
    secondaryContainer: Color(0xFFB91C1C),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFEF2F2),
    tertiary: Color(0xFFB45309),
    tertiaryContainer: Color(0xFFD97706),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF6F7F4),
    onBackground: Color(0xFF020617),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0E1712),
    onSurfaceVariant: Color(0xFF5B6862),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF0F2EE),
    surfaceContainer: Color(0xFFE8EBE6),
    surfaceContainerHigh: Color(0xFFDFE4DD),
    surfaceContainerHighest: Color(0xFFD6DCD4),
    borderPrimary: Color(0xFF475569),
    borderSecondary: Color(0xFFE3E7E1),
    borderTertiary: Color(0xFFEFF2ED),
    error: Color(0xFF991B1B),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEE2E2),
    success: Color(0xFF059669),
    warning: Color(0xFFF59E0B),
  );

  static const AppPalette ember = AppPalette(
    id: 'ember',
    label: 'فحمي + برتقالي',
    feel: 'أسود فحمي وبرتقالي دافي، تباين عالي وواضح من بعيد',
    arabicFontFamily: 'IBM Plex Sans Arabic',
    primary: Color(0xFF1F1B16),
    primaryContainer: Color(0xFF332C24),
    onPrimary: Color(0xFFFFF8F1),
    onPrimaryContainer: Color(0xFFFFE3CC),
    secondary: Color(0xFFB3261E),
    secondaryContainer: Color(0xFF8C1D18),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFFE4E1),
    tertiary: Color(0xFFD9490B),
    tertiaryContainer: Color(0xFFF97316),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFFAF6F0),
    onBackground: Color(0xFF17120D),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF17120D),
    onSurfaceVariant: Color(0xFF6B5F53),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF3EDE4),
    surfaceContainer: Color(0xFFEAE2D6),
    surfaceContainerHigh: Color(0xFFDFD5C6),
    surfaceContainerHighest: Color(0xFFD3C7B5),
    borderPrimary: Color(0xFF8A7A69),
    borderSecondary: Color(0xFFE6DCCC),
    borderTertiary: Color(0xFFF0E8DC),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE3E1),
    success: Color(0xFF2E7D32),
    warning: Color(0xFFC2410C),
  );

  static const AppPalette navy = AppPalette(
    id: 'navy',
    label: 'كحلي + تركواز',
    feel: 'كحلي غامق وتركواز، هادي وشيك وإحساس تقني',
    arabicFontFamily: 'Almarai',
    primary: Color(0xFF102A43),
    primaryContainer: Color(0xFF1B3A57),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryContainer: Color(0xFFD7E9F7),
    secondary: Color(0xFFB3261E),
    secondaryContainer: Color(0xFF8C1D18),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFFE4E1),
    tertiary: Color(0xFF0B7A86),
    tertiaryContainer: Color(0xFF0E9AA7),
    onTertiary: Color(0xFFFFFFFF),
    background: Color(0xFFF4F7FB),
    onBackground: Color(0xFF0B1B2B),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0B1B2B),
    onSurfaceVariant: Color(0xFF5A6B7B),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEDF2F8),
    surfaceContainer: Color(0xFFE2E9F2),
    surfaceContainerHigh: Color(0xFFD5DFEB),
    surfaceContainerHighest: Color(0xFFC7D4E3),
    borderPrimary: Color(0xFF7C8FA3),
    borderSecondary: Color(0xFFDCE5EF),
    borderTertiary: Color(0xFFE9EFF6),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE3E1),
    success: Color(0xFF12805C),
    warning: Color(0xFFB45309),
  );

  static const AppPalette violet = AppPalette(
    id: 'violet',
    label: 'بنفسجي + ليموني',
    feel: 'بنفسجي غامق مع لمسات ليموني، جرافيكي وملفت',
    arabicFontFamily: 'Tajawal',
    primary: Color(0xFF3B1D6E),
    primaryContainer: Color(0xFF4C2A85),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryContainer: Color(0xFFEDE4FF),
    secondary: Color(0xFFB3261E),
    secondaryContainer: Color(0xFF8C1D18),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFFE4E1),
    tertiary: Color(0xFF5F7000),
    tertiaryContainer: Color(0xFFC6D82F),
    onTertiary: Color(0xFF1A1030),
    background: Color(0xFFF7F5FB),
    onBackground: Color(0xFF1A1030),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1A1030),
    onSurfaceVariant: Color(0xFF615B73),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF1EDF9),
    surfaceContainer: Color(0xFFE7E1F3),
    surfaceContainerHigh: Color(0xFFDAD2EB),
    surfaceContainerHighest: Color(0xFFCDC3E2),
    borderPrimary: Color(0xFF8B84A0),
    borderSecondary: Color(0xFFE4DEF0),
    borderTertiary: Color(0xFFEFEBF7),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE3E1),
    success: Color(0xFF2E7D32),
    warning: Color(0xFFA15C00),
  );

  static const AppPalette royal = AppPalette(
    id: 'royal',
    label: 'أزرق ملكي + ذهبي',
    feel: 'أزرق ملكي غامق مع ذهبي، إحساس راقي وموثوق',
    arabicFontFamily: 'Almarai',
    primary: Color(0xFF1E3A8A),
    primaryContainer: Color(0xFF24479E),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryContainer: Color(0xFFE3ECFF),
    secondary: Color(0xFFB3261E),
    secondaryContainer: Color(0xFF8C1D18),
    onSecondary: Color(0xFFFFFFFF),
    onSecondaryContainer: Color(0xFFFFE4E1),
    tertiary: Color(0xFF8A5F00),
    tertiaryContainer: Color(0xFFD9A521),
    onTertiary: Color(0xFF1A1206),
    background: Color(0xFFF5F7FC),
    onBackground: Color(0xFF0B1220),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0B1220),
    onSurfaceVariant: Color(0xFF5A6478),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEDF1F9),
    surfaceContainer: Color(0xFFE2E8F4),
    surfaceContainerHigh: Color(0xFFD5DEEC),
    surfaceContainerHighest: Color(0xFFC7D2E4),
    borderPrimary: Color(0xFF7B879B),
    borderSecondary: Color(0xFFDCE3EF),
    borderTertiary: Color(0xFFE9EEF6),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE3E1),
    success: Color(0xFF1B7F5A),
    warning: Color(0xFFB45309),
  );

  static const List<AppPalette> all = [emerald, ember, navy, violet, royal];

  static AppPalette byId(String? id) {
    for (final palette in all) {
      if (palette.id == id) return palette;
    }
    return emerald;
  }
}

/// اللوحة الشغالة دلوقتي. الثيم بيقرأ منها كل لون، فلما تتغير
/// ونعيد بناء التطبيق كل الشاشات بتاخد اللوحة الجديدة.
abstract class ActivePalette {
  static AppPalette value = AppPalettes.emerald;
}
