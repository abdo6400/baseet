import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/layout/app_rail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';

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
    Icons.home_outlined,
    Icons.shopping_cart_outlined,
    Icons.people_outline,
    Icons.inventory_2_outlined,
    Icons.bar_chart_outlined,
    Icons.receipt_long_outlined,
    Icons.settings_outlined,
    Icons.point_of_sale_outlined,
  ];

  /// ترتيب الشريط الجانبي: جهات الشغل الأساسية الأول،
  /// والحاجات الإدارية تحت.
  static const railMain = [0, 1, 7, 3, 2, 5, 4];

  void select(BuildContext context, int index) {
    context.read<BusinessCubit>().load();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= AppBreakpoints.desktop;
          const bottom = [0, 1, 2, 6];
          final active = bottom.contains(navigationShell.currentIndex)
              ? bottom.indexOf(navigationShell.currentIndex)
              : 0;
          final onTransfer =
              GoRouterState.of(context).uri.path.endsWith('/transfer');
          return PopScope(
            canPop: navigationShell.currentIndex == 0,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && navigationShell.currentIndex != 0) {
                select(context, 0);
              }
            },
            child: Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    if (wide)
                      AppRail(
                        main: [
                          for (final i in railMain)
                            AppRailEntry(
                              label: labels[i].lang,
                              icon: icons[i],
                              selected: navigationShell.currentIndex == i,
                              onTap: () => select(context, i),
                            ),
                        ],
                        bottom: [
                          AppRailEntry(
                            label: labels[6].lang,
                            icon: Icons.settings_outlined,
                            selected: navigationShell.currentIndex == 6 &&
                                !onTransfer,
                            onTap: () => select(context, 6),
                          ),
                          AppRailEntry(
                            label: 'simple.backup'.lang,
                            icon: Icons.backup_outlined,
                            selected: onTransfer,
                            onTap: () => context.push(AppRoutes.transfer),
                          ),
                        ],
                      ),
                    if (wide) const VerticalDivider(width: 1),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1400),
                          child: navigationShell,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: wide
                  ? null
                  : NavigationBar(
                      selectedIndex: active,
                      indicatorColor: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.12),
                      onDestinationSelected: (i) => select(context, bottom[i]),
                      destinations: bottom
                          .map(
                            (i) => NavigationDestination(
                              icon: Icon(icons[i]),
                              selectedIcon: Icon(
                                icons[i],
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              label: labels[i].lang,
                            ),
                          )
                          .toList(),
                    ),
            ),
          );
        },
      );
}
