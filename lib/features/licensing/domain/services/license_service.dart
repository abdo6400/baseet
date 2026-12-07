import 'dart:io';

import 'package:baseet/features/licensing/data/datasources/license_local_datasource.dart';
import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:baseet/features/licensing/domain/services/activation_code.dart';

/// كل حسابات التجربة والتفعيل في مكان واحد.
class LicenseService {
  static const int invoicesLimit = 50;
  static const int daysLimit = 30;

  final LicenseLocalDataSource local;
  final ActivationVerifier verifier;

  LicenseService(this.local, this.verifier);

  /// كود الجهاز اللي بيتعرض للمحل ويبعته لصاحب البرنامج.
  Future<String> deviceCode() async => deviceCodeOf(
        deviceId: await local.deviceId(),
        hostname: _hostname(),
      );

  String _hostname() {
    try {
      return Platform.localHostname;
    } catch (_) {
      return 'unknown';
    }
  }

  /// أول تشغيل بيسجّل بداية التجربة، وبعدها المدة بتتحسب منها.
  Future<DateTime> _trialStart() async {
    final raw = await local.read(LicenseLocalDataSource.trialStartKey);
    final parsed = raw == null ? null : DateTime.tryParse(raw);
    if (parsed != null) return parsed;
    final now = DateTime.now();
    await local.write(
        LicenseLocalDataSource.trialStartKey, now.toIso8601String());
    return now;
  }

  Future<LicenseStatus> status() async {
    final invoices = await local.invoiceCount();
    final start = await _trialStart();
    final days = DateTime.now().difference(start).inDays;
    var activated = false;
    final code = await local.read(LicenseLocalDataSource.codeKey);
    if (code != null && code.isNotEmpty) {
      final result = await verifier.verify(
        rawCode: code,
        deviceCode: await deviceCode(),
      );
      activated = result.ok;
    }
    final state = activated
        ? LicenseState.activated
        : (invoices >= invoicesLimit || days >= daysLimit)
            ? LicenseState.trialEnded
            : LicenseState.trial;
    return LicenseStatus(
      state: state,
      invoicesUsed: invoices,
      daysUsed: days < 0 ? 0 : days,
    );
  }

  /// بيرجع null لو التفعيل نجح، أو سبب الفشل.
  Future<ActivationFailure?> activate(String rawCode) async {
    final result = await verifier.verify(
      rawCode: rawCode,
      deviceCode: await deviceCode(),
    );
    if (!result.ok) return result.failure;
    final cleaned =
        rawCode.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').toUpperCase();
    await local.write(LicenseLocalDataSource.codeKey, cleaned);
    await local.write(LicenseLocalDataSource.activatedAtKey,
        DateTime.now().toIso8601String());
    return null;
  }
}
