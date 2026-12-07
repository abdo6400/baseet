import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// حالة التفعيل للعرض على الشاشة (سطر التجربة والبانر وصف الإعدادات).
/// بياخد دالة بتقرا الحالة، عشان التست يقدر يحقن حالة معروفة.
class LicenseCubit extends Cubit<LicenseStatus?> {
  LicenseCubit(this._read) : super(null);

  final Future<LicenseStatus> Function() _read;

  Future<void> load() async => emit(await _read());

  /// بعد أي بيع أو شراء الأرقام بتتغير، فبنقراها من جديد.
  Future<void> refresh() => load();
}
