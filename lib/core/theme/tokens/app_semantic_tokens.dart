import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/palettes/app_palette_info.dart';
import 'package:baseet/core/theme/tokens/app_primitive_tokens.dart';

/// ألوان الوضع الفاتح. كل لون بيتختار من اللوحة الشغالة وقت البناء
/// (--dart-define=PALETTE=ember|navy|violet)، فالافتراضي هو أخضر بسيط.
/// الاختيار بـ const conditional عشان الثيم كله يفضل const وسريع.
abstract class AppLightSemanticTokens {
  static const String _id = AppPaletteInfo.id;

  static const Color primary = _id == 'ember'
      ? Color(0xFF1F1B16)
      : _id == 'navy'
          ? Color(0xFF102A43)
          : _id == 'violet'
              ? Color(0xFF3B1D6E)
              : Color(0xFF0B5C3B);

  static const Color primaryContainer = _id == 'ember'
      ? Color(0xFF332C24)
      : _id == 'navy'
          ? Color(0xFF1B3A57)
          : _id == 'violet'
              ? Color(0xFF4C2A85)
              : Color(0xFF12744C);

  static const Color onPrimary = _id == 'ember'
      ? Color(0xFFFFF8F1)
      : _id == 'navy'
          ? Color(0xFFFFFFFF)
          : _id == 'violet'
              ? Color(0xFFFFFFFF)
              : Color(0xFFFFFFFF);

  static const Color onPrimaryContainer = _id == 'ember'
      ? Color(0xFFFFE3CC)
      : _id == 'navy'
          ? Color(0xFFD7E9F7)
          : _id == 'violet'
              ? Color(0xFFEDE4FF)
              : Color(0xFFECFDF5);

  static const Color secondary = _id == 'ember'
      ? Color(0xFFB3261E)
      : _id == 'navy'
          ? Color(0xFFB3261E)
          : _id == 'violet'
              ? Color(0xFFB3261E)
              : Color(0xFF991B1B);

  static const Color secondaryContainer = _id == 'ember'
      ? Color(0xFF8C1D18)
      : _id == 'navy'
          ? Color(0xFF8C1D18)
          : _id == 'violet'
              ? Color(0xFF8C1D18)
              : Color(0xFFB91C1C);

  static const Color onSecondary = _id == 'ember'
      ? Color(0xFFFFFFFF)
      : _id == 'navy'
          ? Color(0xFFFFFFFF)
          : _id == 'violet'
              ? Color(0xFFFFFFFF)
              : Color(0xFFFFFFFF);

  static const Color onSecondaryContainer = _id == 'ember'
      ? Color(0xFFFFE4E1)
      : _id == 'navy'
          ? Color(0xFFFFE4E1)
          : _id == 'violet'
              ? Color(0xFFFFE4E1)
              : Color(0xFFFEF2F2);

  static const Color tertiary = _id == 'ember'
      ? Color(0xFFD9490B)
      : _id == 'navy'
          ? Color(0xFF0B7A86)
          : _id == 'violet'
              ? Color(0xFF5F7000)
              : Color(0xFFB45309);

  static const Color tertiaryContainer = _id == 'ember'
      ? Color(0xFFF97316)
      : _id == 'navy'
          ? Color(0xFF0E9AA7)
          : _id == 'violet'
              ? Color(0xFFC6D82F)
              : Color(0xFFD97706);

  static const Color onTertiary = _id == 'ember'
      ? Color(0xFFFFFFFF)
      : _id == 'navy'
          ? Color(0xFFFFFFFF)
          : _id == 'violet'
              ? Color(0xFF1A1030)
              : Color(0xFFFFFFFF);

  static const Color background = _id == 'ember'
      ? Color(0xFFFAF6F0)
      : _id == 'navy'
          ? Color(0xFFF4F7FB)
          : _id == 'violet'
              ? Color(0xFFF7F5FB)
              : Color(0xFFF6F7F4);

  static const Color onBackground = _id == 'ember'
      ? Color(0xFF17120D)
      : _id == 'navy'
          ? Color(0xFF0B1B2B)
          : _id == 'violet'
              ? Color(0xFF1A1030)
              : Color(0xFF020617);

  static const Color surface = _id == 'ember'
      ? Color(0xFFFFFFFF)
      : _id == 'navy'
          ? Color(0xFFFFFFFF)
          : _id == 'violet'
              ? Color(0xFFFFFFFF)
              : Color(0xFFFFFFFF);

  static const Color onSurface = _id == 'ember'
      ? Color(0xFF17120D)
      : _id == 'navy'
          ? Color(0xFF0B1B2B)
          : _id == 'violet'
              ? Color(0xFF1A1030)
              : Color(0xFF0E1712);

  static const Color onSurfaceVariant = _id == 'ember'
      ? Color(0xFF6B5F53)
      : _id == 'navy'
          ? Color(0xFF5A6B7B)
          : _id == 'violet'
              ? Color(0xFF615B73)
              : Color(0xFF5B6862);

  static const Color surfaceContainerLowest = _id == 'ember'
      ? Color(0xFFFFFFFF)
      : _id == 'navy'
          ? Color(0xFFFFFFFF)
          : _id == 'violet'
              ? Color(0xFFFFFFFF)
              : Color(0xFFFFFFFF);

  static const Color surfaceContainerLow = _id == 'ember'
      ? Color(0xFFF3EDE4)
      : _id == 'navy'
          ? Color(0xFFEDF2F8)
          : _id == 'violet'
              ? Color(0xFFF1EDF9)
              : Color(0xFFF0F2EE);

  static const Color surfaceContainer = _id == 'ember'
      ? Color(0xFFEAE2D6)
      : _id == 'navy'
          ? Color(0xFFE2E9F2)
          : _id == 'violet'
              ? Color(0xFFE7E1F3)
              : Color(0xFFE8EBE6);

  static const Color surfaceContainerHigh = _id == 'ember'
      ? Color(0xFFDFD5C6)
      : _id == 'navy'
          ? Color(0xFFD5DFEB)
          : _id == 'violet'
              ? Color(0xFFDAD2EB)
              : Color(0xFFDFE4DD);

  static const Color surfaceContainerHighest = _id == 'ember'
      ? Color(0xFFD3C7B5)
      : _id == 'navy'
          ? Color(0xFFC7D4E3)
          : _id == 'violet'
              ? Color(0xFFCDC3E2)
              : Color(0xFFD6DCD4);

  static const Color borderPrimary = _id == 'ember'
      ? Color(0xFF8A7A69)
      : _id == 'navy'
          ? Color(0xFF7C8FA3)
          : _id == 'violet'
              ? Color(0xFF8B84A0)
              : Color(0xFF475569);

  static const Color borderSecondary = _id == 'ember'
      ? Color(0xFFE6DCCC)
      : _id == 'navy'
          ? Color(0xFFDCE5EF)
          : _id == 'violet'
              ? Color(0xFFE4DEF0)
              : Color(0xFFE3E7E1);

  static const Color borderTertiary = _id == 'ember'
      ? Color(0xFFF0E8DC)
      : _id == 'navy'
          ? Color(0xFFE9EFF6)
          : _id == 'violet'
              ? Color(0xFFEFEBF7)
              : Color(0xFFEFF2ED);

  static const Color error = _id == 'ember'
      ? Color(0xFFB3261E)
      : _id == 'navy'
          ? Color(0xFFB3261E)
          : _id == 'violet'
              ? Color(0xFFB3261E)
              : Color(0xFF991B1B);

  static const Color onError = _id == 'ember'
      ? Color(0xFFFFFFFF)
      : _id == 'navy'
          ? Color(0xFFFFFFFF)
          : _id == 'violet'
              ? Color(0xFFFFFFFF)
              : Color(0xFFFFFFFF);

  static const Color errorContainer = _id == 'ember'
      ? Color(0xFFFBE3E1)
      : _id == 'navy'
          ? Color(0xFFFBE3E1)
          : _id == 'violet'
              ? Color(0xFFFBE3E1)
              : Color(0xFFFEE2E2);

  static const Color success = _id == 'ember'
      ? Color(0xFF2E7D32)
      : _id == 'navy'
          ? Color(0xFF12805C)
          : _id == 'violet'
              ? Color(0xFF2E7D32)
              : Color(0xFF059669);

  static const Color warning = _id == 'ember'
      ? Color(0xFFC2410C)
      : _id == 'navy'
          ? Color(0xFFB45309)
          : _id == 'violet'
              ? Color(0xFFA15C00)
              : Color(0xFFF59E0B);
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
