import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:baseet/core/theme/app_page_transitions.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';
import 'package:baseet/core/theme/builder/app_input_theme_builder.dart';
import 'package:baseet/core/theme/builder/app_text_theme_builder.dart';

/// بناء الثيم مرة واحدة للوضعين. الفرق بين الفاتح والليلي في الألوان بس،
/// وكل الأشكال (نص، زراير، كروت، حوارات) بتتبني من نفس المكان — عشان
/// الشاشة تفضل بنفس الشكل مهما اتغيرت اللوحة أو الوضع.
ThemeData buildAppTheme({
  required bool dark,
  String? fontFamily,
  Locale? locale,
}) {
  final ar = locale?.languageCode != 'en';
  final bodyFont = fontFamily ??
      (ar
          ? AppTypographyTokens.arabicFontFamily
          : AppTypographyTokens.englishFontFamily);

  // الألوان: كل واحد بياخد نسخته من الوضع.
  final Color background;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color containerLowest;
  final Color containerLow;
  final Color container;
  final Color containerHigh;
  final Color containerHighest;
  final Color borderPrimary;
  final Color borderSecondary;
  final Color borderTertiary;

  if (dark) {
    background = AppDarkSemanticTokens.background;
    surface = AppDarkSemanticTokens.surface;
    onSurface = AppDarkSemanticTokens.onSurface;
    onSurfaceVariant = AppDarkSemanticTokens.onSurfaceVariant;
    primary = AppDarkSemanticTokens.primary;
    onPrimary = AppDarkSemanticTokens.onPrimary;
    primaryContainer = AppDarkSemanticTokens.primaryContainer;
    onPrimaryContainer = AppDarkSemanticTokens.onPrimaryContainer;
    secondary = AppDarkSemanticTokens.secondary;
    onSecondary = AppDarkSemanticTokens.onSecondary;
    secondaryContainer = AppDarkSemanticTokens.secondaryContainer;
    onSecondaryContainer = AppDarkSemanticTokens.onSecondaryContainer;
    tertiary = AppDarkSemanticTokens.tertiary;
    onTertiary = AppDarkSemanticTokens.onTertiary;
    tertiaryContainer = AppDarkSemanticTokens.tertiaryContainer;
    error = AppDarkSemanticTokens.error;
    onError = AppDarkSemanticTokens.onError;
    errorContainer = AppDarkSemanticTokens.errorContainer;
    containerLowest = AppDarkSemanticTokens.surfaceContainerLowest;
    containerLow = AppDarkSemanticTokens.surfaceContainerLow;
    container = AppDarkSemanticTokens.surfaceContainer;
    containerHigh = AppDarkSemanticTokens.surfaceContainerHigh;
    containerHighest = AppDarkSemanticTokens.surfaceContainerHighest;
    borderPrimary = AppDarkSemanticTokens.borderPrimary;
    borderSecondary = AppDarkSemanticTokens.borderSecondary;
    borderTertiary = AppDarkSemanticTokens.borderTertiary;
  } else {
    background = AppLightSemanticTokens.background;
    surface = AppLightSemanticTokens.surface;
    onSurface = AppLightSemanticTokens.onSurface;
    onSurfaceVariant = AppLightSemanticTokens.onSurfaceVariant;
    primary = AppLightSemanticTokens.primary;
    onPrimary = AppLightSemanticTokens.onPrimary;
    primaryContainer = AppLightSemanticTokens.primaryContainer;
    onPrimaryContainer = AppLightSemanticTokens.onPrimaryContainer;
    secondary = AppLightSemanticTokens.secondary;
    onSecondary = AppLightSemanticTokens.onSecondary;
    secondaryContainer = AppLightSemanticTokens.secondaryContainer;
    onSecondaryContainer = AppLightSemanticTokens.onSecondaryContainer;
    tertiary = AppLightSemanticTokens.tertiary;
    onTertiary = AppLightSemanticTokens.onTertiary;
    tertiaryContainer = AppLightSemanticTokens.tertiaryContainer;
    error = AppLightSemanticTokens.error;
    onError = AppLightSemanticTokens.onError;
    errorContainer = AppLightSemanticTokens.errorContainer;
    containerLowest = AppLightSemanticTokens.surfaceContainerLowest;
    containerLow = AppLightSemanticTokens.surfaceContainerLow;
    container = AppLightSemanticTokens.surfaceContainer;
    containerHigh = AppLightSemanticTokens.surfaceContainerHigh;
    containerHighest = AppLightSemanticTokens.surfaceContainerHighest;
    borderPrimary = AppLightSemanticTokens.borderPrimary;
    borderSecondary = AppLightSemanticTokens.borderSecondary;
    borderTertiary = AppLightSemanticTokens.borderTertiary;
  }

  final textTheme = buildAppTextTheme(
    defaultColor: onSurface,
    fontFamily: fontFamily,
    locale: locale,
  );

  final scheme = (dark ? ColorScheme.dark() : ColorScheme.light()).copyWith(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    secondary: secondary,
    onSecondary: onSecondary,
    secondaryContainer: secondaryContainer,
    onSecondaryContainer: onSecondaryContainer,
    tertiary: tertiary,
    onTertiary: onTertiary,
    tertiaryContainer: tertiaryContainer,
    onTertiaryContainer: onPrimaryContainer,
    error: error,
    onError: onError,
    errorContainer: errorContainer,
    onErrorContainer: onSurface,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceVariant,
    surfaceContainerLowest: containerLowest,
    surfaceContainerLow: containerLow,
    surfaceContainer: container,
    surfaceContainerHigh: containerHigh,
    surfaceContainerHighest: containerHighest,
    outline: borderSecondary,
    outlineVariant: borderTertiary,
    inverseSurface: dark ? containerHighest : primary,
    onInverseSurface: dark ? onSurface : onPrimary,
    surfaceTint: Colors.transparent,
    scrim: const Color(0x66101820),
  );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
  );
  final buttonText = TextStyle(
    fontFamily: bodyFont,
    fontWeight: AppTypographyTokens.weightSemibold,
    fontSize: 14,
    height: 1.2,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    fontFamily: bodyFont,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    primaryColor: primary,
    textTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[
      AppSemanticColors(
        success: dark
            ? AppDarkSemanticTokens.success
            : AppLightSemanticTokens.success,
        warning: dark
            ? AppDarkSemanticTokens.warning
            : AppLightSemanticTokens.warning,
        accent: tertiary,
        debt: secondary,
        credit: dark
            ? AppDarkSemanticTokens.success
            : AppLightSemanticTokens.success,
      ),
    ],
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        TargetPlatform.android: AppPageTransitionsBuilder(),
        TargetPlatform.iOS: AppPageTransitionsBuilder(),
        TargetPlatform.windows: AppPageTransitionsBuilder(),
        TargetPlatform.macOS: AppPageTransitionsBuilder(),
        TargetPlatform.linux: AppPageTransitionsBuilder(),
      },
    ),
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: AppSpacing.s4,
      toolbarHeight: 60,
      titleTextStyle: TextStyle(
        fontFamily: AppTypographyTokens.displayFontFamily,
        fontSize: AppTypographyTokens.headlineLarge,
        fontWeight: AppTypographyTokens.weightBold,
        color: onSurface,
      ),
      iconTheme: IconThemeData(size: 22, color: onSurface),
      actionsIconTheme: IconThemeData(size: 22, color: onSurfaceVariant),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: borderTertiary, width: 1),
      ),
    ),
    inputDecorationTheme: buildAppInputTheme(
      fillColor: dark ? containerLow : surface,
      borderColor: borderSecondary,
      focusBorderColor: primary,
      errorBorderColor: error,
      labelColor: onSurfaceVariant,
      hintColor: onSurfaceVariant.withValues(alpha: 0.72),
      fontFamily: bodyFont,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        disabledBackgroundColor: containerHigh,
        disabledForegroundColor: onSurfaceVariant,
        elevation: 0,
        minimumSize: const Size(0, 44),
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        textStyle: buttonText,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 0,
        minimumSize: const Size(0, 44),
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        backgroundColor: surface,
        side: BorderSide(color: borderSecondary),
        minimumSize: const Size(0, 44),
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: onSurfaceVariant,
        minimumSize: const Size(36, 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: primary,
      disabledColor: container,
      side: BorderSide(color: borderSecondary),
      labelStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 12.5,
        fontWeight: AppTypographyTokens.weightMedium,
        color: onSurface,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 12.5,
        fontWeight: AppTypographyTokens.weightSemibold,
        color: onPrimary,
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: 6),
      shape: const StadiumBorder(),
      showCheckmark: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: BorderSide(color: borderTertiary),
      ),
      titleTextStyle: textTheme.headlineMedium,
      contentTextStyle: textTheme.bodyMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: surface,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: borderTertiary,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: onSurfaceVariant,
      textColor: onSurface,
      minVerticalPadding: AppSpacing.s2,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: const Color(0x33101820),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: borderTertiary),
      ),
      textStyle: textTheme.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? containerHigh : primary,
      contentTextStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        color: dark ? onSurface : onPrimary,
      ),
      actionTextColor: dark ? tertiary : tertiaryContainer,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      insetPadding: const EdgeInsets.all(AppSpacing.s4),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: dark ? containerHigh : primary,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      textStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 12,
        color: dark ? onSurface : onPrimary,
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 6),
      waitDuration: const Duration(milliseconds: 500),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: onSurface,
      unselectedLabelColor: onSurfaceVariant,
      indicatorColor: primary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        fontWeight: AppTypographyTokens.weightSemibold,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        fontWeight: AppTypographyTokens.weightMedium,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: BorderSide(color: borderPrimary, width: 1.4),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? primary
            : Colors.transparent,
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? primary : borderPrimary,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? onPrimary
            : (dark ? containerHighest : surface),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? primary : containerHigh,
      ),
      trackOutlineColor: WidgetStateProperty.all(borderSecondary),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: container,
      circularTrackColor: container,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStateProperty.all(
        onSurfaceVariant.withValues(alpha: 0.32),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: primary,
      selectionColor: primary.withValues(alpha: 0.18),
      selectionHandleColor: primary,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: Colors.transparent,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? primary
              : onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: bodyFont,
          fontSize: 11.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? primary
              : onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface,
      indicatorColor: container,
      selectedIconTheme: IconThemeData(size: 22, color: primary),
      unselectedIconTheme: IconThemeData(size: 22, color: onSurfaceVariant),
      selectedLabelTextStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: bodyFont,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: onSurfaceVariant,
      ),
    ),
  );
}
