import 'package:baseet/features/device_transfer/services/backup_stamp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a backup is due when there is none or it is a week old', () {
    final now = DateTime(2026, 12, 7, 12);
    expect(BackupStamp.due(null, now), isTrue);
    expect(
      BackupStamp.due(now.subtract(const Duration(days: 6)), now),
      isFalse,
    );
    expect(BackupStamp.due(now.subtract(const Duration(days: 7)), now), isTrue);
  });

  test('saving a backup records the time', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await BackupStamp.lastSaved(), isNull);
    final at = DateTime(2026, 12, 7, 9, 30);
    await BackupStamp.markSaved(at);
    expect(await BackupStamp.lastSaved(), at);
  });
}
