import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// حفظ ملف CSV في مكان يختاره المستخدم، بنفس طريقة حفظ النسخة الاحتياطية:
/// نافذة حفظ على ويندوز، و«حفظ في» على أندرويد.
///
/// بيرجّع مسار الملف اللي اتكتب، أو null لو المستخدم قفل النافذة.
class CsvSaver {
  const CsvSaver();

  Future<String?> save({
    required String fileName,
    required String content,
  }) async {
    final result = await FilePicker.saveFile(
      fileName: fileName,
      allowedExtensions: const ['csv'],
      bytes: Uint8List.fromList(utf8.encode(content)),
    );
    if (result == null) return null;
    return result.isScheme('file') ? result.toFilePath() : result.toString();
  }

  /// اسم ملف بالتاريخ عشان التصدير المتكرر ما يدوسش على اللي قبله.
  static String datedName(String prefix, DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '$prefix-${at.year}${two(at.month)}${two(at.day)}'
        '-${two(at.hour)}${two(at.minute)}.csv';
  }
}
