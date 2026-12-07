import 'package:material_ui/material_ui.dart';

/// مدد وحركات موحّدة لكل الأنيميشن في التطبيق.
/// كلها قصيرة عمدًا: الحركة توضّح اللي حصل وما تأخّرش الكاشير.
class AppMotion {
  const AppMotion._();

  /// ضغطة زرار أو كارت.
  static const Duration fast = Duration(milliseconds: 120);

  /// دخول عنصر جديد (سطر في السلة مثلًا).
  static const Duration normal = Duration(milliseconds: 200);

  /// انتقال بين شاشة وشاشة.
  static const Duration page = Duration(milliseconds: 220);

  /// مدة ظهور علامة نجاح العملية قبل ما تتشال.
  static const Duration success = Duration(milliseconds: 850);

  static const Curve ease = Curves.easeOutCubic;
  static const Curve pop = Curves.easeOutBack;
}
