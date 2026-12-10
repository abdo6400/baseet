import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/business_usecases.dart';

class StoreSettingsState {
  final bool busy, saved;
  final String? error;
  const StoreSettingsState({this.busy = false, this.saved = false, this.error});
}

class StoreSettingsCubit extends Cubit<StoreSettingsState> {
  final SaveStoreInfoUseCase saveStoreInfo;
  StoreSettingsCubit(this.saveStoreInfo) : super(const StoreSettingsState());
  Future<void> save(
    String name, {
    String phone = '',
    String address = '',
  }) async {
    if (state.busy) return;
    emit(const StoreSettingsState(busy: true));
    final result = await saveStoreInfo(
      StoreInfoParams(name: name, phone: phone, address: address),
    );
    if (!isClosed) {
      result.fold(
        (f) => emit(StoreSettingsState(error: f.message)),
        (_) => emit(const StoreSettingsState(saved: true)),
      );
    }
  }
}
