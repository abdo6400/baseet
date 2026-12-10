import 'package:sqflite/sqflite.dart';

import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/core/services/actor_context.dart';
import 'package:baseet/core/services/operation_context.dart';

import '../../domain/entities/staff_draft.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/entities/staff_role.dart';
import '../../domain/services/pin_hasher.dart';
import '../models/staff_model.dart';

/// الموظفين وصلاحياتهم، والموظف الشغال على الجهاز دلوقتي.
///
/// الموظف الحالي بيتخزن في إعدادات المحل (مفتاح واحد)، والبرنامج بيفتح
/// عليه في كل تشغيل، فالكاشير مش مضطر يختار نفسه كل مرة.
class StaffLocalDataSource {
  final AppDatabase database;
  final OperationContext clock;
  final ActorContext actors;

  StaffLocalDataSource(this.database, this.clock, this.actors);

  static const String sessionKey = 'activeStaffId';

  Future<List<StaffMember>> list() async {
    final db = await database.database;
    final rows = await db.query(
      'staff',
      orderBy: "CASE WHEN role = 'owner' THEN 0 ELSE 1 END, name",
    );
    return rows.map(StaffModel.fromMap).toList();
  }

  Future<StaffMember> save(StaffDraft draft) async {
    final db = await database.database;
    final name = draft.name.trim();
    final id = draft.id ?? clock.newId('staff');

    return db.transaction((txn) async {
      final duplicates = await txn.query(
        'staff',
        columns: ['id'],
        where: 'name = ? AND id <> ?',
        whereArgs: [name, id],
      );
      if (duplicates.isNotEmpty) {
        throw const ValidationException(message: 'staff.error_duplicate_name');
      }

      final existing = await txn.query(
        'staff',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final isNew = existing.isEmpty;
      if (!isNew) {
        final currentRole = StaffRole.fromName(
          existing.single['role'] as String?,
        );
        // آخر صاحب محل في البرنامج ماينفعش يتغير دوره، وإلا مفيش حد
        // يقدر يدير الموظفين والصلاحيات تاني.
        if (currentRole == StaffRole.owner && draft.role != StaffRole.owner) {
          final owners = await txn.rawQuery(
            "SELECT COUNT(*) AS count FROM staff WHERE role = 'owner' AND isActive = 1",
          );
          if (((owners.single['count'] as num?)?.toInt() ?? 0) <= 1) {
            throw const ValidationException(message: 'staff.error_last_owner');
          }
        }
      }

      final pin = draft.pin;
      String? pinHash;
      String? pinSalt;
      var keepPin = isNew ? false : (pin == null);
      if (pin != null && pin.isNotEmpty) {
        pinSalt = PinHasher.newSalt();
        pinHash = await PinHasher.hash(pin, pinSalt);
        keepPin = false;
      }

      final member = StaffModel(
        id: id,
        name: name,
        role: draft.role,
        permissions: draft.role.hasEverything
            ? draft.role.defaultPermissions
            : draft.permissions,
        isActive: draft.isActive,
        hasPin: keepPin
            ? (existing.single['pinHash'] as String?)?.isNotEmpty ?? false
            : pinHash != null,
        phone: (draft.phone?.trim().isEmpty ?? true)
            ? null
            : draft.phone!.trim(),
        createdAt: isNew
            ? clock.now()
            : DateTime.parse(existing.single['createdAt'] as String),
      );

      final values = StaffModel.toMap(
        member,
        pinHash: pinHash,
        pinSalt: pinSalt,
        keepPin: keepPin,
        existingPinHash: isNew ? null : existing.single['pinHash'] as String?,
        existingPinSalt: isNew ? null : existing.single['pinSalt'] as String?,
      );

      if (isNew) {
        await txn.insert(
          'staff',
          values,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      } else {
        await txn.update('staff', values, where: 'id = ?', whereArgs: [id]);
      }

      // لو الموظف اللي على الجهاز اتقفل أو اتغير اسمه، الجلسة تتحدّث معاه.
      final sessionRows = await txn.query(
        'store_settings',
        where: 'key = ?',
        whereArgs: [sessionKey],
        limit: 1,
      );
      if (sessionRows.isNotEmpty &&
          sessionRows.single['value'] == id &&
          member.isActive) {
        actors.setActor(Actor(id: member.id, name: member.name));
      }
      return member;
    });
  }

  Future<void> delete(String id) async {
    final db = await database.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'staff',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw const ValidationException(message: 'staff.error_missing');
      }
      if (StaffRole.fromName(rows.single['role'] as String?) ==
          StaffRole.owner) {
        final owners = await txn.rawQuery(
          "SELECT COUNT(*) AS count FROM staff WHERE role = 'owner' AND isActive = 1",
        );
        if (((owners.single['count'] as num?)?.toInt() ?? 0) <= 1) {
          throw const ValidationException(message: 'staff.error_last_owner');
        }
      }
      final sessionRows = await txn.query(
        'store_settings',
        where: 'key = ?',
        whereArgs: [sessionKey],
        limit: 1,
      );
      if (sessionRows.isNotEmpty && sessionRows.single['value'] == id) {
        throw const ValidationException(message: 'staff.error_current_user');
      }
      await txn.delete('staff', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<bool> verifyPin({required String staffId, required String pin}) async {
    final db = await database.database;
    final rows = await db.query(
      'staff',
      where: 'id = ?',
      whereArgs: [staffId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const ValidationException(message: 'staff.error_missing');
    }
    final hashValue = rows.single['pinHash'] as String?;
    final salt = rows.single['pinSalt'] as String?;
    // موظف من غير رقم سري بيدخل على طول.
    if (hashValue == null || hashValue.isEmpty || salt == null) return true;
    return PinHasher.matches(pin: pin, salt: salt, hashValue: hashValue);
  }

  Future<StaffMember?> session() async {
    final db = await database.database;
    final rows = await db.query(
      'store_settings',
      where: 'key = ?',
      whereArgs: [sessionKey],
      limit: 1,
    );
    final storedId = rows.isEmpty ? null : rows.single['value'] as String?;

    StaffMember? member;
    if (storedId != null) {
      final staffRows = await db.query(
        'staff',
        where: 'id = ? AND isActive = 1',
        whereArgs: [storedId],
        limit: 1,
      );
      if (staffRows.isNotEmpty) member = StaffModel.fromMap(staffRows.single);
    }
    // مفيش جلسة أو الموظف اتشال: بنرجع لأول صاحب محل نشط.
    if (member == null) {
      final owners = await db.query(
        'staff',
        where: "role = 'owner' AND isActive = 1",
        orderBy: 'createdAt',
        limit: 1,
      );
      if (owners.isNotEmpty) member = StaffModel.fromMap(owners.single);
    }
    if (member != null) {
      actors.setActor(Actor(id: member.id, name: member.name));
      if (storedId != member.id) await _writeSession(db, member.id);
    }
    return member;
  }

  Future<void> setSession(String staffId) async {
    final db = await database.database;
    final rows = await db.query(
      'staff',
      where: 'id = ? AND isActive = 1',
      whereArgs: [staffId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const ValidationException(message: 'staff.error_missing');
    }
    final member = StaffModel.fromMap(rows.single);
    await _writeSession(db, member.id);
    actors.setActor(Actor(id: member.id, name: member.name));
  }

  Future<void> _writeSession(DatabaseExecutor db, String staffId) async {
    await db.rawInsert(
      'INSERT OR REPLACE INTO store_settings(key,value) VALUES(?,?)',
      [sessionKey, staffId],
    );
  }
}
