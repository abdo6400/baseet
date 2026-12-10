import 'dart:convert';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/features/licensing/data/datasources/license_local_datasource.dart';
import 'package:baseet/features/licensing/domain/entities/license_status.dart';
import 'package:baseet/features/licensing/domain/services/activation_code.dart';
import 'package:baseet/features/licensing/domain/services/license_service.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// التجربة ٥٠ فاتورة أو ٣٠ يوم، والتفعيل بكود موقّع، كله أوفلاين.
void main() {
  sqfliteFfiInit();
  late Database db;
  late AppDatabase database;
  late LicenseLocalDataSource local;
  late LicenseService service;
  late Ed25519 algorithm;
  late KeyPair keyPair;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchema(db);
    database = AppDatabase.forTesting(db);
    local = LicenseLocalDataSource(database);
    algorithm = Ed25519();
    keyPair = await algorithm.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    service = LicenseService(
      local,
      ActivationVerifier(base32Encode((publicKey as SimplePublicKey).bytes)),
    );
  });

  // قاعدة الـin-memory واحدة على مستوى الملف، فبنقفلها بعد كل تست.
  tearDown(() async => db.close());

  Future<void> addInvoices(int count) async {
    for (var i = 0; i < count; i++) {
      await db.insert('orders', {
        'id': 'o$i',
        'invoiceNumber': 'INV-$i',
        'totalAmount': 10.0,
        'paidAmount': 10.0,
        'remainingAmount': 0.0,
        'paymentMethod': 'cash',
        'createdAt': DateTime.now().toIso8601String(),
        'taxAmount': 0.0,
        'taxRate': 0.0,
      });
    }
  }

  test('جهاز جديد: تجربة من أول يوم', () async {
    final status = await service.status();
    expect(status.state, LicenseState.trial);
    expect(status.invoicesUsed, 0);
    expect(status.daysUsed, 0);
    expect(status.canCreateRecords, isTrue);
  });

  test('٥٠ فاتورة بتقفل التجربة', () async {
    await addInvoices(50);
    final status = await service.status();
    expect(status.state, LicenseState.trialEnded);
    expect(status.canCreateRecords, isFalse);
  });

  test('٤٩ فاتورة لسه مسموحة', () async {
    await addInvoices(49);
    final status = await service.status();
    expect(status.state, LicenseState.trial);
    expect(status.invoicesLeft, 1);
  });

  test('٣٠ يوم بتقفل التجربة', () async {
    await local.write(
      LicenseLocalDataSource.trialStartKey,
      DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
    );
    final status = await service.status();
    expect(status.state, LicenseState.trialEnded);
  });

  test('السطر بيعرض اللي هيخلص الأول', () async {
    await addInvoices(45); // فاضل ٥ فواتير
    await local.write(
      LicenseLocalDataSource.trialStartKey,
      DateTime.now().subtract(const Duration(days: 27)).toIso8601String(),
    );
    final status = await service.status();
    expect(status.invoicesLeft, 5);
    expect(status.daysLeft, 3);
    expect(status.daysRunOutFirst, isTrue);
    expect(status.remainingOfFirstLimit, 3);
  });

  test('كود موقّع بيفعّل الجهاز', () async {
    final device = await service.deviceCode();
    final signature = await algorithm.sign(
      utf8.encode('baseet1|$device'),
      keyPair: keyPair,
    );
    final code = base32Encode([...utf8.encode(device), ...signature.bytes]);
    final failure = await service.activate(code);
    expect(failure, isNull);
    final status = await service.status();
    expect(status.state, LicenseState.activated);
    // متفعل يعني بيسجّل حتى لو عدّى ٥٠ فاتورة.
    await addInvoices(60);
    expect((await service.status()).state, LicenseState.activated);
  });

  test('كود لجهاز تاني مابيفعّلش', () async {
    final signature = await algorithm.sign(
      utf8.encode('baseet1|ZZZZ9999'),
      keyPair: keyPair,
    );
    final code = base32Encode([...utf8.encode('ZZZZ9999'), ...signature.bytes]);
    final failure = await service.activate(code);
    expect(failure, ActivationFailure.otherDevice);
    expect((await service.status()).state, LicenseState.trial);
  });

  test('نسخة مش متظبطة بمفتاح بتقولها صريحة', () async {
    final unset = LicenseService(
      local,
      const ActivationVerifier(
        '0000000000000000000000000000000000000000000000000000',
      ),
    );
    final device = await unset.deviceCode();
    final signature = await algorithm.sign(
      utf8.encode('baseet1|$device'),
      keyPair: keyPair,
    );
    final code = base32Encode([...utf8.encode(device), ...signature.bytes]);
    expect(await unset.activate(code), ActivationFailure.notConfigured);
  });

  test('مفاتيح التفعيل مابتتكتبش في النسخة الاحتياطية', () async {
    await local.deviceId();
    expect(await local.read(LicenseLocalDataSource.deviceIdKey), isNotNull);
    expect(
      LicenseLocalDataSource.keys,
      contains(LicenseLocalDataSource.deviceIdKey),
    );
  });
}
