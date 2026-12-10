import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:baseet/features/licensing/presentation/license_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// شريط حالة التفعيل على الرئيسية: سطر هادي في التجربة، وبانر واضح
/// بعد ما التجربة تخلص. متفعل؟ مفيش شريط خالص.
class TrialStrip extends StatelessWidget {
  const TrialStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LicenseCubit, LicenseStatus?>(
      builder: (context, status) {
        if (status == null || status.isActivated) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final ended = status.state == LicenseState.trialEnded;
        final tint = ended ? scheme.error : scheme.tertiary;
        final message = ended
            ? 'license.ended_banner'.lang
            : _trialLine(status);
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: AppSpacing.s3),
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: ended ? AppSpacing.s3 : AppSpacing.s2,
          ),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: ended ? 0.10 : 0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tint.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(
                ended ? Icons.lock_outline : Icons.timer_outlined,
                size: 18,
                color: tint,
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: ended ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (ended) ...[
                const SizedBox(width: AppSpacing.s2),
                TextButton(
                  onPressed: () => context.push(AppRoutes.activation),
                  child: Text('license.activate_action'.lang),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// سطر واحد بس: اللي هيخلص الأول من الفواتير ولا المدة.
  String _trialLine(LicenseStatus status) {
    final days = status.daysRunOutFirst;
    final left = status.remainingOfFirstLimit;
    if (days && left <= 3) {
      return licensePlural('license.last_days', left);
    }
    return licensePlural(days ? 'license.days' : 'license.invoices', left);
  }
}
