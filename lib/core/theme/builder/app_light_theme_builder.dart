import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:baseet/core/theme/app_page_transitions.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';
import 'package:baseet/core/theme/builder/app_input_theme_builder.dart';
import 'package:baseet/core/theme/builder/app_text_theme_builder.dart';

ThemeData buildAppLightTheme({String? fontFamily, Locale? locale}) {
  // نفس الخط المستخدم في الثيم لازم يتحدد في ستايلات النافبار، وإلا النص العربي
  // بيتحول لمربعات فاضية على الشاشات الكبيرة.
  final effectiveFontFamily =
      fontFamily ??
      (locale?.languageCode == 'ar'
          ? AppTypographyTokens.arabicFontFamily
          : AppTypographyTokens.englishFontFamily);
  final textTheme = buildAppTextTheme(
    defaultColor: AppLightSemanticTokens.onBackground,
    fontFamily: fontFamily,
    locale: locale,
  );

  return ThemeData(
    // نفس انتقال الشاشات في كل مكان: ظهور ناعم مع رفعة صغيرة.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        TargetPlatform.android: AppPageTransitionsBuilder(),
        TargetPlatform.iOS: AppPageTransitionsBuilder(),
        TargetPlatform.windows: AppPageTransitionsBuilder(),
        TargetPlatform.macOS: AppPageTransitionsBuilder(),
        TargetPlatform.linux: AppPageTransitionsBuilder(),
      },
    ),
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily:
        fontFamily ??
        (locale?.languageCode == 'ar'
            ? AppTypographyTokens.arabicFontFamily
            : AppTypographyTokens.englishFontFamily),
    scaffoldBackgroundColor: AppLightSemanticTokens.background,
    primaryColor: AppLightSemanticTokens.primary,
    colorScheme: ColorScheme.light(
      primary: AppLightSemanticTokens.primary,
      onPrimary: AppLightSemanticTokens.onPrimary,
      primaryContainer: AppLightSemanticTokens.primaryContainer,
      onPrimaryContainer: AppLightSemanticTokens.onPrimaryContainer,
      secondary: AppLightSemanticTokens.secondary,
      onSecondary: AppLightSemanticTokens.onSecondary,
      secondaryContainer: AppLightSemanticTokens.secondaryContainer,
      onSecondaryContainer: AppLightSemanticTokens.onSecondaryContainer,
      tertiary: AppLightSemanticTokens.tertiary,
      onTertiary: AppLightSemanticTokens.onTertiary,
      surface: AppLightSemanticTokens.surface,
      onSurface: AppLightSemanticTokens.onSurface,
      onSurfaceVariant: AppLightSemanticTokens.onSurfaceVariant,
      surfaceContainerLowest: AppLightSemanticTokens.surfaceContainerLowest,
      surfaceContainerLow: AppLightSemanticTokens.surfaceContainerLow,
      surfaceContainer: AppLightSemanticTokens.surfaceContainer,
      surfaceContainerHigh: AppLightSemanticTokens.surfaceContainerHigh,
      surfaceContainerHighest: AppLightSemanticTokens.surfaceContainerHighest,
      error: AppLightSemanticTokens.error,
      onError: AppLightSemanticTokens.onError,
      outline: AppLightSemanticTokens.borderSecondary,
      outlineVariant: AppLightSemanticTokens.borderTertiary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppLightSemanticTokens.surface,
      foregroundColor: AppLightSemanticTokens.primary,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppLightSemanticTokens.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: AppLightSemanticTokens.borderTertiary,
          width: 1.0,
        ),
      ),
    ),
    inputDecorationTheme: buildAppInputTheme(
      fillColor: AppLightSemanticTokens.surfaceContainerLowest,
      borderColor: AppLightSemanticTokens.borderTertiary,
      focusBorderColor: AppLightSemanticTokens.primary,
      errorBorderColor: AppLightSemanticTokens.error,
      labelColor: AppLightSemanticTokens.onSurfaceVariant,
      hintColor: AppPrimitiveTokens.slate400,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppLightSemanticTokens.primary,
        foregroundColor: AppLightSemanticTokens.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: TextStyle(
          fontFamily: effectiveFontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppLightSemanticTokens.onSurface,
        side: BorderSide(color: AppLightSemanticTokens.borderTertiary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: TextStyle(
          fontFamily: effectiveFontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppLightSemanticTokens.primary,
        foregroundColor: AppLightSemanticTokens.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: TextStyle(
          fontFamily: effectiveFontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppLightSemanticTokens.primary,
        textStyle: TextStyle(
          fontFamily: effectiveFontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppLightSemanticTokens.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: AppLightSemanticTokens.primaryContainer.withValues(
        alpha: 0.14,
      ),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? AppLightSemanticTokens.primary
              : AppLightSemanticTokens.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: effectiveFontFamily,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppLightSemanticTokens.primary
              : AppLightSemanticTokens.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: AppLightSemanticTokens.surface,
      indicatorColor: AppLightSemanticTokens.primaryContainer.withValues(
        alpha: 0.14,
      ),
      selectedIconTheme: IconThemeData(
        size: 22,
        color: AppLightSemanticTokens.primary,
      ),
      unselectedIconTheme: IconThemeData(
        size: 22,
        color: AppLightSemanticTokens.onSurfaceVariant,
      ),
      selectedLabelTextStyle: TextStyle(
        fontFamily: effectiveFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppLightSemanticTokens.primary,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: effectiveFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppLightSemanticTokens.onSurfaceVariant,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppLightSemanticTokens.primary,
      foregroundColor: AppLightSemanticTokens.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: AppLightSemanticTokens.borderTertiary,
      thickness: 1,
      space: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppLightSemanticTokens.surfaceContainerLow,
      selectedColor: AppLightSemanticTokens.primary,
      side: BorderSide(color: AppLightSemanticTokens.borderTertiary),
      labelStyle: TextStyle(
        fontFamily: effectiveFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppLightSemanticTokens.onSurface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppLightSemanticTokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppLightSemanticTokens.surface,
      surfaceTintColor: Colors.transparent,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppLightSemanticTokens.onSurfaceVariant,
      textColor: AppLightSemanticTokens.onSurface,
    ),
    textTheme: textTheme,
  );
}
