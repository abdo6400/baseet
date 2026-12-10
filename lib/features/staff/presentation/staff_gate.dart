import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/extensions/translation_extension.dart';

import '../domain/entities/staff_permission.dart';
import 'cubits/staff_session_cubit.dart';

/// هل الموظف اللي على الجهاز مسموح له بالحاجة دي؟ (بيتابع تغيّر الجلسة)
bool canDo(BuildContext context, StaffPermission permission) =>
    context.watch<StaffSessionCubit>().allows(permission);

/// نفس السؤال لكن من غير ما الشاشة تتابع: للأكشن اللي بيتنفذ مرة واحدة.
bool canDoNow(BuildContext context, StaffPermission permission) =>
    context.read<StaffSessionCubit>().allows(permission);

/// بيحمي أكشن: لو مش مسموح، بيقول للموظف مين يقدر يعمله وبيرجع false.
Future<bool> ensurePermission(
  BuildContext context,
  StaffPermission permission,
) async {
  if (canDoNow(context, permission)) return true;
  final staff = context.read<StaffSessionCubit>().state.staff;
  if (!context.mounted) return false;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('staff.no_permission_title'.lang),
      content: Text(
        'staff.no_permission_body'.trArgs(
          args: [permission.labelKey.lang, staff?.name ?? '—'],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text('common_confirm'.lang),
        ),
      ],
    ),
  );
  return false;
}
