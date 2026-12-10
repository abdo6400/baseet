import 'package:easy_localization/easy_localization.dart';
import 'package:baseet/core/utils/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:toastification/toastification.dart';

import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/app/router/route_config.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/app_theme.dart';
import 'package:baseet/core/theme/theme_bloc/theme_bloc.dart';
import 'package:baseet/core/theme/theme_bloc/theme_state.dart';
import 'package:baseet/core/utils/constants_manager.dart';
import 'package:baseet/core/utils/strings_manager.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_bloc.dart';
import 'package:baseet/features/inventory/presentation/blocs/inventory_list/inventory_list_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_bloc.dart';
import 'package:baseet/features/reports/presentation/blocs/reports/reports_bloc.dart';
import 'package:baseet/features/notifications/presentation/cubits/notifications_cubit.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:baseet/features/shifts/presentation/cubits/shifts_cubit.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_session_cubit.dart';

class BaseetApp extends StatelessWidget {
  const BaseetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<BusinessCubit>(create: (_) => sl<BusinessCubit>()..load()),
        BlocProvider<ThemeBloc>.value(value: sl<ThemeBloc>()),
        BlocProvider<CartBloc>.value(value: sl<CartBloc>()),
        BlocProvider<PosCatalogBloc>(create: (_) => sl<PosCatalogBloc>()),
        BlocProvider<CustomersListBloc>(create: (_) => sl<CustomersListBloc>()),
        BlocProvider<InventoryListBloc>(create: (_) => sl<InventoryListBloc>()),
        BlocProvider<ReportsBloc>(create: (_) => sl<ReportsBloc>()),
        BlocProvider<NotificationsCubit>(
            create: (_) => sl<NotificationsCubit>()..load()),
        BlocProvider<LicenseCubit>(create: (_) => sl<LicenseCubit>()..load()),
        // مين شغال على الجهاز، والوردية المفتوحة: الاتنين على مستوى البرنامج
        // عشان الكاشير والتقارير يشوفوا نفس الحالة.
        BlocProvider<StaffSessionCubit>(
            create: (_) => sl<StaffSessionCubit>()..load()),
        BlocProvider<ShiftsCubit>(create: (_) => sl<ShiftsCubit>()..load()),
      ],
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder: (context, themeState) {
          return ToastificationWrapper(
            child: MaterialApp.router(
              // مفتاح بيعتمد على اللوحة والوضع: لما اللوحة تتغير الشجرة كلها
              // بتتبني من جديد، فمفيش لون قديم بيفضل على الشاشة.
              key: ValueKey(
                  'app-${themeState.mode.name}-${themeState.paletteId}'),
              debugShowCheckedModeBanner: false,
              // نصوص Material لازم تيجي من material_ui نفسه، مش من flutter_localizations،
              // وإلا الشاشات بترمي "No MaterialLocalizations found".
              localizationsDelegates: appLocalizationDelegates(context),
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              themeMode: themeState.mode,
              theme: AppTheme.buildLight(locale: context.locale),
              darkTheme: AppTheme.buildDark(locale: context.locale),
              scaffoldMessengerKey: ConstantsManager.snackBarKey,
              routerConfig: sl<AppRouter>().router,
              onGenerateTitle: (context) => StringsManager.appName.lang,
              builder: (context, child) {
                final mediaQueryData = MediaQuery.of(context);
                final clampedTextScaler = mediaQueryData.textScaler.clamp(
                  minScaleFactor: 1.0,
                  maxScaleFactor: 1.15,
                );
                return MediaQuery(
                  data: mediaQueryData.copyWith(
                    textScaler: clampedTextScaler,
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
