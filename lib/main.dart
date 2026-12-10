import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:baseet/app/app.dart';
import 'package:baseet/app/di/locator.dart';
import 'package:baseet/core/services/system_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:baseet/core/utils/assets_manager.dart';
import 'package:baseet/core/utils/constants_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid || Platform.isIOS) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  await EasyLocalization.ensureInitialized();
  await initLocator();

  // بنسجّل إشعارات النظام مرة واحدة عند التشغيل، عشان إذن أندرويد يظهر
  // والقناة تتعمل قبل أول تنبيه. لو النظام رفض، التطبيق بيكمّل عادي بالجرس.
  try {
    await GetIt.instance<SystemNotifications>().initialize();
  } catch (_) {
    // مفيش إشعارات نظام على الجهاز ده؛ الجرس شغال.
  }

  runApp(
    EasyLocalization(
      supportedLocales: ConstantsManager.supportedLocales,
      path: AssetsManager.translationsPath,
      fallbackLocale: const Locale(ConstantsManager.arabicLocale),
      startLocale: const Locale(ConstantsManager.arabicLocale),
      child: const BaseetApp(),
    ),
  );
}
