import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

class ThemeState extends Equatable {
  final ThemeMode mode;

  /// لوحة الألوان الشغالة (id).
  final String paletteId;

  const ThemeState({this.mode = ThemeMode.light, this.paletteId = 'emerald'});

  ThemeState copyWith({ThemeMode? mode, String? paletteId}) {
    return ThemeState(
      mode: mode ?? this.mode,
      paletteId: paletteId ?? this.paletteId,
    );
  }

  @override
  List<Object?> get props => [mode, paletteId];
}
