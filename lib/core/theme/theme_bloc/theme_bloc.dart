import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/theme/palettes/app_palette.dart';
import 'package:baseet/core/theme/theme_bloc/theme_event.dart';
import 'package:baseet/core/theme/theme_bloc/theme_state.dart';

/// الوضع (فاتح/غامق) + لوحة الألوان. الاتنين بيتحفظوا ويفضلوا بعد
/// ما التطبيق يتقفل، والتغيير بيبان على طول من غير إعادة تشغيل.
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  static const String _themeKey = 'app_theme_mode';
  static const String _paletteKey = 'app_palette';
  final SharedPreferences _prefs;

  ThemeBloc(this._prefs)
      : super(
          ThemeState(
            mode: _getInitialMode(_prefs),
            paletteId: _getInitialPaletteId(_prefs),
          ),
        ) {
    // اللوحة المحفوظة لازم تتفعّل قبل أول بناء للتطبيق.
    ActivePalette.value = AppPalettes.byId(state.paletteId);
    on<ToggleThemeEvent>(_onToggleTheme);
    on<ChangePaletteEvent>(_onChangePalette);
  }

  static ThemeMode _getInitialMode(SharedPreferences prefs) {
    final modeString = prefs.getString(_themeKey);
    if (modeString == 'dark') return ThemeMode.dark;
    if (modeString == 'light') return ThemeMode.light;
    return ThemeMode.light;
  }

  static String _getInitialPaletteId(SharedPreferences prefs) =>
      AppPalettes.byId(prefs.getString(_paletteKey)).id;

  Future<void> _onToggleTheme(
    ToggleThemeEvent event,
    Emitter<ThemeState> emit,
  ) async {
    emit(state.copyWith(mode: event.mode));
    await _prefs.setString(
      _themeKey,
      event.mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  Future<void> _onChangePalette(
    ChangePaletteEvent event,
    Emitter<ThemeState> emit,
  ) async {
    final palette = AppPalettes.byId(event.paletteId);
    // بنغيّر اللوحة الأول وبعدين بنبلّغ، عشان إعادة البناء تقرأ الألوان الجديدة.
    ActivePalette.value = palette;
    emit(state.copyWith(paletteId: palette.id));
    await _prefs.setString(_paletteKey, palette.id);
  }
}
