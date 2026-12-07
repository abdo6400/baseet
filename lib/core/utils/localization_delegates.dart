import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// نصوص Material والـ Widgets والـ Cupertino لازم تيجي من material_ui نفسه،
/// مش من flutter_localizations، وإلا الشاشات بترمي "No MaterialLocalizations found".
/// وبنضيف delegate بتاع easy_localization عشان الترجمة العربية.
List<LocalizationsDelegate<dynamic>> appLocalizationDelegates(
  BuildContext context,
) {
  final easyDelegate = EasyLocalization.of(context)!.delegates.first;
  return [...GlobalMaterialLocalizations.delegates, easyDelegate];
}
