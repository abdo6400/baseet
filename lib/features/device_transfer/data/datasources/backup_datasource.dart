import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:baseet/core/database/app_database.dart';
import 'package:baseet/core/error/exceptions.dart';
import 'package:baseet/features/licensing/data/datasources/license_local_datasource.dart';
import 'package:baseet/features/audit/data/datasources/audit_recorder.dart';
import 'package:baseet/features/audit/domain/entities/audit_action.dart';

import '../../domain/entities/backup_snapshot.dart';

class BackupDataSource {
  /// كل جداول البيانات اللي بتتعامل مع Shop: الأصناف، الفواتير، المرتجعات،
  /// حركة المخزون، الموردين والمشتريات. أي جدول جديد لازم يتضاف هنا،
  /// وإلا النسخة الاحتياطية تطلع ناقصة من غير ما حد ياخد باله.
  static const tables = [
    'categories',
    'products',
    'customers',
    'orders',
    'order_items',
    'debt_transactions',
    'sales_returns',
    'sales_return_items',
    'stock_movements',
    'suppliers',
    'purchases',
    'purchase_items',
    'supplier_payments',
    'store_settings',
    // الموظفين والورديات وسجل التدقيق: من غيرهم النسخة ترجع من غير
    // مسؤول عن الفلوس ومن غير سجل يثبت مين عمل إيه.
    'staff',
    'shifts',
    'audit_log',
  ];

  /// نسخة 3: نفس الجداول من غير الموظفين والورديات وسجل التدقيق.
  static const version3Tables = [
    'categories',
    'products',
    'customers',
    'orders',
    'order_items',
    'debt_transactions',
    'sales_returns',
    'sales_return_items',
    'stock_movements',
    'suppliers',
    'purchases',
    'purchase_items',
    'supplier_payments',
    'store_settings',
  ];

  /// نسخة 2 كانت بتنقل 7 جداول بس. بنقبلها عشان النسخ القديمة تفضل تفتح.
  static const legacyTables = [
    'categories',
    'products',
    'customers',
    'orders',
    'order_items',
    'debt_transactions',
    'store_settings',
  ];
  static const int version = 4;
  static const maxBytes = 32 * 1024 * 1024;
  final AppDatabase database;
  final Directory documents;

  /// اختياري عشان الاختبارات والاستخدام القديم يفضل شغال.
  final AuditRecorder? audit;

  BackupDataSource(this.database, this.documents, [this.audit]);
  Never invalid() =>
      throw const ValidationException(message: 'simple.invalid_backup');

  /// [recordAudit] بيتقفل للنسخة اللي بتتحفظ تلقائيًا قبل الاسترجاع،
  /// عشان السجل مايتزحمش بنسخ مش حد طلبها.
  Future<BackupSnapshot> export({bool recordAudit = true}) async {
    final db = await database.database;
    final data = await db.transaction((txn) async {
      final rows = <String, dynamic>{};
      for (final table in tables) {
        // مفاتيح التفعيل مابتطلعش في النسخة: التفعيل لكل جهاز لوحده.
        final where = table == 'store_settings'
            ? 'key NOT IN (${List.filled(LicenseLocalDataSource.keys.length, '?').join(',')})'
            : null;
        rows[table] = (await txn.query(
          table,
          where: where,
          whereArgs: where == null ? null : LicenseLocalDataSource.keys,
        ))
            .map((row) => Map<String, Object?>.from(row))
            .toList();
      }
      if (recordAudit) {
        await audit?.record(
          txn,
          action: AuditAction.backupExported,
          entity: 'backup',
          description:
              'نسخة احتياطية: ${(rows['products'] as List).length} صنف، '
              '${(rows['customers'] as List).length} عميل، '
              '${(rows['orders'] as List).length} فاتورة',
        );
      }
      return rows;
    });
    final attachments = <String, String>{};
    var attachmentBytes = 0;
    for (final table in ['orders', 'debt_transactions']) {
      for (final row in data[table] as List) {
        final path = row['receiptPath'];
        if (path is String && await File(path).exists()) {
          final file = File(path);
          attachmentBytes += await file.length();
          if (attachmentBytes > maxBytes ~/ 2) invalid();
          final id = attachments.length.toString();
          attachments[id] = base64Encode(await file.readAsBytes());
          row['receiptPath'] = 'attachment:$id';
        } else {
          row['receiptPath'] = null;
        }
      }
    }
    return inspect(
      jsonEncode({
        'format': 'baseet',
        'version': version,
        'createdAt': DateTime.now().toIso8601String(),
        'tables': data,
        'attachments': attachments,
      }),
    );
  }

  BackupSnapshot inspect(String contents) {
    try {
      if (utf8.encode(contents).length > maxBytes) invalid();
      final data = jsonDecode(contents) as Map<String, dynamic>;
      // بنقبل نسخة 3 (كل الجداول) ونسخة 2 (القديمة، 7 جداول).
      final expected = switch (data['version']) {
        4 => tables,
        3 => version3Tables,
        2 => legacyTables,
        _ => null,
      };
      if (data['format'] != 'baseet' || expected == null) invalid();
      final rows = data['tables'] as Map<String, dynamic>;
      if (rows.length != expected.length ||
          expected.any(
            (t) => rows[t] is! List || (rows[t] as List).length > 100000,
          )) {
        invalid();
      }
      final attachments = data['attachments'] as Map<String, dynamic>;
      for (final entry in attachments.entries) {
        if (!RegExp(r'^\d+$').hasMatch(entry.key) || entry.value is! String) {
          invalid();
        }
        base64Decode(entry.value as String);
      }
      for (final table in expected) {
        final ids = <String>{};
        for (final row in rows[table] as List) {
          if (row is! Map<String, dynamic>) invalid();
          final id = row[table == 'store_settings' ? 'key' : 'id'];
          if (id is! String || id.isEmpty || !ids.add(id)) invalid();
          for (final entry in row.entries) {
            final value = entry.value;
            if (value != null && value is! String && value is! num) invalid();
            if (value is num && (!value.isFinite || value < 0)) invalid();
          }
          final receipt = row['receiptPath'];
          if (receipt != null &&
              (receipt is! String ||
                  !receipt.startsWith('attachment:') ||
                  !attachments.containsKey(receipt.substring(11)))) {
            invalid();
          }
        }
      }
      final customers = {for (final row in rows['customers']) row['id']};
      final products = {for (final row in rows['products']) row['id']};
      final orders = {for (final row in rows['orders']) row['id']};
      final categories = {for (final row in rows['categories']) row['id']};
      for (final row in rows['products']) {
        if (!categories.contains(row['categoryId'])) invalid();
      }
      for (final row in rows['orders']) {
        if (row['customerId'] != null &&
            !customers.contains(row['customerId'])) {
          invalid();
        }
      }
      for (final row in rows['order_items']) {
        if (!orders.contains(row['orderId']) ||
            !products.contains(row['productId'])) {
          invalid();
        }
      }
      for (final row in rows['debt_transactions']) {
        if (!customers.contains(row['customerId'])) invalid();
      }
      // الجداول الجديدة: بنتأكد إن كل سطر مربوط برأسه الموجود فعلًا.
      if (expected == tables) {
        final suppliers = {for (final row in rows['suppliers']) row['id']};
        final purchases = {for (final row in rows['purchases']) row['id']};
        final returns = {for (final row in rows['sales_returns']) row['id']};
        for (final row in rows['purchases']) {
          if (!suppliers.contains(row['supplierId'])) invalid();
        }
        for (final row in rows['purchase_items']) {
          if (!purchases.contains(row['purchaseId'])) invalid();
        }
        for (final row in rows['supplier_payments']) {
          if (!suppliers.contains(row['supplierId'])) invalid();
        }
        for (final row in rows['sales_returns']) {
          if (!orders.contains(row['orderId'])) invalid();
        }
        for (final row in rows['sales_return_items']) {
          if (!returns.contains(row['returnId'])) invalid();
        }
      }
      return BackupSnapshot(
        contents: contents,
        createdAt: DateTime.parse(data['createdAt'] as String),
        products: (rows['products'] as List).length,
        customers: (rows['customers'] as List).length,
        invoices: (rows['orders'] as List).length,
      );
    } catch (_) {
      invalid();
    }
  }

  Future<void> restore(BackupSnapshot snapshot) async {
    final verified = inspect(snapshot.contents);
    final data = jsonDecode(verified.contents) as Map<String, dynamic>;
    final rows = data['tables'] as Map<String, dynamic>;
    // بنمسح ونكتب الجداول اللي في الملف نفسه، مش قايمة ثابتة، عشان نسخة
    // قديمة (7 جداول) تترجع من غير ما نحاول نكتب جداول مش موجودة فيها.
    final fileTables = rows.keys.toList();
    final db = await database.database;
    // Retain a recovery copy before replacing any local records.
    await documents.create(recursive: true);
    final safety = await export(recordAudit: false);
    await File(p.join(documents.path, 'before-transfer.baseet'))
        .writeAsString(safety.contents, flush: true);
    final folder = Directory(
      p.join(
        documents.path,
        'receipts',
        '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 30)}',
      ),
    );
    await folder.create(recursive: true);
    try {
      final attachments = data['attachments'] as Map<String, dynamic>;
      for (final entry in attachments.entries) {
        await File(p.join(folder.path, entry.key))
            .writeAsBytes(base64Decode(entry.value as String), flush: true);
      }
      await db.transaction((txn) async {
        // Reject unknown columns before altering the database.
        for (final table in fileTables) {
          final columns = {
            for (final row in await txn.rawQuery('PRAGMA table_info($table)'))
              row['name'],
          };
          for (final row in rows[table]) {
            if ((row as Map).keys.any((key) => !columns.contains(key))) {
              invalid();
            }
          }
        }
        // بنفضّي كل جداول البيانات، حتى اللي مش في الملف، عشان النسخة
        // القديمة متسيبش مشتريات أو مرتجعات معلّقة من غير فواتيرها.
        for (final table in tables.reversed) {
          // بنمسح البيانات كلها، ومفاتيح التفعيل بس هي اللي بتفضل على الجهاز.
          if (table == 'store_settings') {
            await txn.delete(
              table,
              where:
                  'key NOT IN (${List.filled(LicenseLocalDataSource.keys.length, '?').join(',')})',
              whereArgs: LicenseLocalDataSource.keys,
            );
          } else {
            await txn.delete(table);
          }
        }
        for (final table in fileTables) {
          for (final raw in rows[table]) {
            final row = Map<String, Object?>.from(raw as Map);
            if (row['receiptPath'] is String) {
              row['receiptPath'] = p.join(
                folder.path,
                (row['receiptPath'] as String).substring(11),
              );
            }
            await txn.insert(table, row);
          }
        }
        // السطر بيتكتب بعد ما جداول الملف تتحط، عشان ما يتمسحش مع الجدول
        // اللي جاي من النسخة نفسها.
        await audit?.record(
          txn,
          action: AuditAction.backupRestored,
          entity: 'backup',
          description: 'استرجاع نسخة احتياطية بتاريخ '
              '${verified.createdAt.toLocal().toString().substring(0, 16)}',
        );
      });
    } catch (_) {
      // Only remove the unique attachment folder created by this operation.
      await folder.delete(recursive: true);
      rethrow;
    }
  }
}
