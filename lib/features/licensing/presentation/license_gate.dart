import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/licensing/domain/services/license_service.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// بيتأكد إنه ينفع يسجّل بيع أو شراء جديد. التجربة خلصت؟ بيوري الحوار
/// وبيرجع false، والبيانات والتقارير والنسخ الاحتياطي بتفضل شغالة.
Future<bool> allowNewRecord(BuildContext context) async {
  final status = await sl<LicenseService>().status();
  if (status.canCreateRecords) return true;
  if (context.mounted) await showTrialEndedDialog(context);
  return false;
}

Future<void> showTrialEndedDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        title: Text('license.ended_title'.lang),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(
            'license.ended_body'.lang,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('license.ok'.lang),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.s1),
            child: FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.push(AppRoutes.activation);
              },
              child: Text(
                'license.activate_action'.lang,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
