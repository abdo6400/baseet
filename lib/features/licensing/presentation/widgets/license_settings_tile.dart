import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:baseet/features/licensing/presentation/license_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// صف التفعيل في الإعدادات: الحالة، والعدّادين مع بعض عشان الصورة كاملة
/// تبقى على بعد ضغطة واحدة.
class LicenseSettingsTile extends StatelessWidget {
  const LicenseSettingsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LicenseCubit, LicenseStatus?>(
      builder: (context, status) {
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            status?.isActivated == true
                ? Icons.verified_outlined
                : Icons.key_outlined,
          ),
          title: Text('license.settings_row'.lang),
          subtitle: Text(_subtitle(status)),
          onTap: () => context.push(AppRoutes.activation),
        );
      },
    );
  }

  String _subtitle(LicenseStatus? status) {
    if (status == null) return '';
    if (status.isActivated) return 'license.settings_active'.lang;
    if (status.state == LicenseState.trialEnded) {
      return 'license.settings_ended'.lang;
    }
    final invoices = licensePlural(
      'license.left_invoices',
      status.invoicesLeft,
    );
    final days = licensePlural('license.left_days', status.daysLeft);
    return '$invoices • $days';
  }
}
