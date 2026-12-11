import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/brand_mark.dart';
import 'package:baseet/core/common/widgets/layout/app_rail.dart';
import 'package:baseet/core/common/widgets/layout/app_top_bar.dart';
import 'package:baseet/core/common/widgets/layout/mobile_tab_bar.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';

/// الشل: على الديسكتوب شريط جانبي ثابت وشريط علوي، وعلى الموبايل
/// شريط علوي خفيف وشريط تنقّل تحت بزرار كاشير في النص.
class MainLayoutPage extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const MainLayoutPage({super.key, required this.navigationShell});

  static const labels = [
    'simple.home',
    'simple.sell',
    'simple.customers',
    'simple.products',
    'simple.reports',
    'simple.purchases',
    'simple.settings',
    'simple.shifts',
  ];

  static const icons = [
    AppIcons.home,
    AppIcons.pos,
    AppIcons.customers,
    AppIcons.products,
    AppIcons.reports,
    AppIcons.purchases,
    AppIcons.settings,
    AppIcons.shifts,
  ];

  /// ترتيب الشريط الجانبي: الشغل اليومي الأول، وبعده المخزون والشركاء،
  /// والمتابعة، والحاجات الإدارية تحت.
  static const railDaily = [0, 1, 7];
  static const railStock = [3, 5, 2];
  static const railFollow = [4];

  void _select(BuildContext context, int index) {
    context.read<BusinessCubit>().load();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= AppBreakpoints.desktop;
        final current = navigationShell.currentIndex;
        final onTransfer =
            GoRouterState.of(context).uri.path.endsWith('/transfer');

        AppRailEntry railEntry(int i) => AppRailEntry(
              label: labels[i].lang,
              icon: icons[i],
              selected: current == i,
              onTap: () => _select(context, i),
            );

        return PopScope(
          canPop: current == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && current != 0) _select(context, 0);
          },
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  if (wide)
                    AppRail(
                      header: const BrandLockup(
                        size: 38,
                        subtitle: 'نظام المحل',
                        onDark: true,
                      ),
                      sections: [
                        AppRailSection(
                          title: 'الشغل اليومي',
                          entries: [
                            for (final i in railDaily) railEntry(i),
                          ],
                        ),
                        AppRailSection(
                          title: 'المخزون والشركاء',
                          entries: [
                            for (final i in railStock) railEntry(i),
                          ],
                        ),
                        AppRailSection(
                          title: 'المتابعة',
                          entries: [
                            for (final i in railFollow) railEntry(i),
                          ],
                        ),
                      ],
                      footer: [
                        AppRailEntry(
                          label: labels[6].lang,
                          icon: AppIcons.settings,
                          selected: current == 6 && !onTransfer,
                          onTap: () => _select(context, 6),
                        ),
                        AppRailEntry(
                          label: 'simple.backup'.lang,
                          icon: AppIcons.backup,
                          selected: onTransfer,
                          onTap: () => context.push(AppRoutes.transfer),
                        ),
                      ],
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        if (wide)
                          Builder(
                            builder: (context) {
                              // عنوان الصفحة بيتكتب جوه الصفحة نفسها،
                              // فالشريط العلوي بيحمل اسم المحل والتاريخ
                              // وحالة الوردية بدل ما يكرر العنوان مرتين.
                              var shop = 'بسيط';
                              try {
                                final name = context
                                    .watch<BusinessCubit>()
                                    .state
                                    .data
                                    .storeName
                                    .trim();
                                if (name.isNotEmpty) shop = name;
                              } catch (_) {}
                              return AppTopBar(
                                title: shop,
                                subtitle: formatArabicDate(DateTime.now()),
                              );
                            },
                          )
                        else
                          const AppMobileBar(),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1360),
                              child: navigationShell,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: wide
                ? null
                : Builder(
                    builder: (context) {
                      // 0 الرئيسية · 1 الأصناف · 2 الكاشير · 3 العملاء · 4 المزيد
                      const branches = [0, 3, 1, 2, 6];
                      final active = branches.indexOf(current);
                      return MobileTabBar(
                        currentIndex: active < 0 ? 4 : active,
                        tabs: [
                          MobileTab(
                            label: labels[0].lang,
                            icon: AppIcons.home,
                          ),
                          MobileTab(
                            label: labels[3].lang,
                            icon: AppIcons.products,
                          ),
                          const MobileTab(
                            label: 'بيع',
                            icon: AppIcons.pos,
                            emphasis: true,
                          ),
                          MobileTab(
                            label: labels[2].lang,
                            icon: AppIcons.customers,
                          ),
                          const MobileTab(
                            label: 'المزيد',
                            icon: AppIcons.more,
                          ),
                        ],
                        onTap: (i) => _select(context, branches[i]),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}
