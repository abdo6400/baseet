/// بيانات اللوحة الشغالة: الاسم والإحساس والخط.
/// الألوان نفسها في app_semantic_tokens.dart.
abstract class AppPaletteInfo {
  static const String id =
      String.fromEnvironment('PALETTE', defaultValue: 'emerald');

  static const String label = id == 'ember'
      ? 'فحمي + برتقالي'
      : id == 'navy'
          ? 'كحلي + تركواز'
          : id == 'violet'
              ? 'بنفسجي + ليموني'
              : 'أخضر بسيط';

  static const String feel = id == 'ember'
      ? 'أسود فحمي وبرتقالي دافي، تباين عالي وواضح من بعيد'
      : id == 'navy'
          ? 'كحلي غامق وتركواز، هادي وشيك وإحساس تقني'
          : id == 'violet'
              ? 'بنفسجي غامق مع لمسات ليموني، جرافيكي وملفت'
              : 'أخضر غامق على أبيض دافي، هادي ومريح';

  static const String arabicFontFamily = id == 'ember'
      ? 'IBM Plex Sans Arabic'
      : id == 'navy'
          ? 'Almarai'
          : id == 'violet'
              ? 'Tajawal'
              : 'IBM Plex Sans Arabic';
}
