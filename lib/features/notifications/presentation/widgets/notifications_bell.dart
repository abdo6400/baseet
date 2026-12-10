import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/app_icons.dart';

import '../cubits/notifications_cubit.dart';
import '../pages/notifications_page.dart';

/// جرس الإشعارات: عليه عدد غير المقروء، وبيفتح صفحة الإشعارات.
class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // لو الشاشة اتبنت لوحدها من غير مزوّد الإشعارات (زي اختبار شاشة)،
    // الجرس مبيظهرش بدل ما يوقع الشاشة.
    NotificationsCubit? cubit;
    try {
      cubit = context.read<NotificationsCubit>();
    } catch (_) {
      cubit = null;
    }
    if (cubit == null) return const SizedBox.shrink();

    return BlocBuilder<NotificationsCubit, NotificationsState>(
      builder: (context, state) {
        final count = state.unreadCount;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'simple.notifications'.lang,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider<NotificationsCubit>.value(
                      value: context.read<NotificationsCubit>(),
                      child: const NotificationsPage(),
                    ),
                  ),
                );
              },
              icon: const AppIcon(AppIcons.notification, size: 22),
            ),
            if (count > 0)
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count > 9 ? '+9' : '$count',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onError,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
