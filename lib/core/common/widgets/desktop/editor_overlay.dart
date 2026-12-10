import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// بيفتح شاشة تحرير في حوار فوق الليستة بدل ما يودّي المستخدم لصفحة تانية.
/// Esc بيقفل الحوار، والنقر برّاه مش بيقفله عشان الشغل مايضيعش بالغلط.
Future<T?> showEditorOverlay<T>(
  BuildContext context, {
  required Widget child,
  double maxWidth = 560,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final height = MediaQuery.sizeOf(dialogContext).height;
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(dialogContext).maybePop(),
        },
        child: Dialog(
          insetPadding: const EdgeInsets.all(24),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: height * 0.9 > 660 ? 660 : height * 0.9,
            ),
            child: child,
          ),
        ),
      );
    },
  );
}
