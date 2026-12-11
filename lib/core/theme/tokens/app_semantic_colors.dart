import 'package:material_ui/material_ui.dart';

/// ألوان معناها ثابت في كل الشاشات: نجاح، تحذير، ولون الفلوس.
/// بتيجي مع الثيم عشان تتغير مع الوضع الليلي واللوحة المختارة.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.warning,
    required this.accent,
    required this.debt,
    required this.credit,
  });

  /// عملية تمّت / رصيد موجب.
  final Color success;

  /// تنبيه: مخزون قارب على النفاد، نسخة احتياطية قديمة.
  final Color warning;

  /// لون الفلوس: الإجماليات وأزرار الدفع.
  final Color accent;

  /// فلوس خارجة / ديون على العملاء.
  final Color debt;

  /// فلوس داخلة / تحصيل.
  final Color credit;

  static const AppSemanticColors fallback = AppSemanticColors(
    success: Color(0xFF2A7355),
    warning: Color(0xFFB0761C),
    accent: Color(0xFFC2541F),
    debt: Color(0xFFA5382A),
    credit: Color(0xFF2A7355),
  );

  static AppSemanticColors of(BuildContext context) =>
      Theme.of(context).extension<AppSemanticColors>() ?? fallback;

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? warning,
    Color? accent,
    Color? debt,
    Color? credit,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      accent: accent ?? this.accent,
      debt: debt ?? this.debt,
      credit: credit ?? this.credit,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      debt: Color.lerp(debt, other.debt, t)!,
      credit: Color.lerp(credit, other.credit, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppSemanticColors get colors => AppSemanticColors.of(this);
}
