import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/services/tax_settings.dart';

class TaxSettingsState {
  final TaxSettings settings;
  final bool busy, saved;
  final String? error;
  const TaxSettingsState({
    this.settings = const TaxSettings(),
    this.busy = false,
    this.saved = false,
    this.error,
  });
}

/// تفعيل الضريبة ونسبتها، وبتتحفظ في إعدادات المحل.
class TaxSettingsCubit extends Cubit<TaxSettingsState> {
  final TaxSettingsStore store;
  TaxSettingsCubit(this.store) : super(const TaxSettingsState());

  Future<void> load() async {
    final settings = await store.read();
    if (!isClosed) emit(TaxSettingsState(settings: settings));
  }

  Future<void> save({
    required bool enabled,
    required double ratePercent,
  }) async {
    if (state.busy) return;
    emit(TaxSettingsState(settings: state.settings, busy: true));
    try {
      final settings = TaxSettings(enabled: enabled, ratePercent: ratePercent);
      await store.save(settings);
      if (!isClosed) emit(TaxSettingsState(settings: settings, saved: true));
    } catch (_) {
      if (!isClosed) {
        emit(
          TaxSettingsState(
            settings: state.settings,
            error: 'validation.storage_error',
          ),
        );
      }
    }
  }
}
