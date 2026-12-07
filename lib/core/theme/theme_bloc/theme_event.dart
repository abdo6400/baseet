import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

abstract class ThemeEvent extends Equatable {
  const ThemeEvent();

  @override
  List<Object?> get props => [];
}

class ToggleThemeEvent extends ThemeEvent {
  final ThemeMode mode;

  const ToggleThemeEvent(this.mode);

  @override
  List<Object?> get props => [mode];
}

/// تغيير لوحة الألوان. التغيير فوري وبيتحفظ.
class ChangePaletteEvent extends ThemeEvent {
  final String paletteId;

  const ChangePaletteEvent(this.paletteId);

  @override
  List<Object?> get props => [paletteId];
}
