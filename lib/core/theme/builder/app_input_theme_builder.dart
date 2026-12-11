import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';

InputDecorationTheme buildAppInputTheme({
  required Color fillColor,
  required Color borderColor,
  required Color focusBorderColor,
  required Color errorBorderColor,
  required Color labelColor,
  required Color hintColor,
  double radius = AppRadius.md,
  String? fontFamily,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecorationTheme(
    filled: true,
    fillColor: fillColor,
    isDense: false,
    contentPadding:
        const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: 13),
    labelStyle: TextStyle(
      color: labelColor,
      fontSize: AppTypographyTokens.bodyMedium,
      fontFamily: fontFamily,
      fontWeight: AppTypographyTokens.weightMedium,
    ),
    floatingLabelStyle: TextStyle(
      color: focusBorderColor,
      fontSize: AppTypographyTokens.bodySmall,
      fontFamily: fontFamily,
      fontWeight: AppTypographyTokens.weightSemibold,
    ),
    hintStyle: TextStyle(
      color: hintColor,
      fontSize: AppTypographyTokens.bodyMedium,
      fontFamily: fontFamily,
    ),
    helperStyle: TextStyle(
      color: hintColor,
      fontSize: AppTypographyTokens.bodySmall,
      fontFamily: fontFamily,
    ),
    errorStyle: TextStyle(
      color: errorBorderColor,
      fontSize: AppTypographyTokens.bodySmall,
      fontFamily: fontFamily,
    ),
    prefixIconColor: labelColor,
    suffixIconColor: labelColor,
    border: border(borderColor, 1),
    enabledBorder: border(borderColor, 1),
    focusedBorder: border(focusBorderColor, 1.6),
    errorBorder: border(errorBorderColor, 1.2),
    focusedErrorBorder: border(errorBorderColor, 1.6),
    disabledBorder: border(borderColor.withValues(alpha: 0.5), 1),
  );
}
