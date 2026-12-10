import 'package:baseet/core/utils/csv_builder.dart';
import 'package:baseet/features/pos/services/quick_cash_settings.dart';
import 'package:flutter_test/flutter_test.dart';

/// تصدير CSV: إكسل يفتح العربي صح، والخانات اللي فيها فاصلة متكسّرش السطور.
void main() {
  test('CSV بيبدأ بعلامة UTF-8 وبينتهي كل سطر بـ CRLF', () {
    final csv = CsvBuilder.table(
      ['الصنف', 'الكمية'],
      [
        ['لبن', 3],
        ['جبنة، رومي', 1],
      ],
    );
    expect(csv.startsWith(CsvBuilder.byteOrderMark), isTrue);
    final lines = csv.substring(1).split('\r\n');
    expect(lines[0], 'الصنف,الكمية');
    expect(lines[1], 'لبن,3');
    // الفاصلة العربية جوه خانة واحدة: السطر لسه سطرين خانات بس.
    expect(lines[2], 'جبنة، رومي,1');
  });

  test('علامات التنصيص والفاصلة والسطر الجديد بيتحموا صح', () {
    expect(CsvBuilder.cell('عادي'), 'عادي');
    expect(CsvBuilder.cell('a,b'), '"a,b"');
    expect(CsvBuilder.cell('قول "آه"'), '"قول ""آه"""');
    expect(CsvBuilder.cell('سطر\nجديد'), '"سطر\nجديد"');
    expect(CsvBuilder.cell(null), '');
    expect(CsvBuilder.number(12.5), '12.50');
  });

  test(
    'فئات الفلوس السريعة: الافتراضي 50/100/200/500 والقراءة بتتحمّل الغلط',
    () {
      expect(QuickCashSettings.defaults, [50, 100, 200, 500]);
      expect(QuickCashSettings.parse(null), [50, 100, 200, 500]);
      expect(QuickCashSettings.parse(''), [50, 100, 200, 500]);
      expect(QuickCashSettings.parse('200,50,100'), [50, 100, 200]);
      // قيم غلط بتتشال، ولو كله غلط بنرجع للافتراضي.
      expect(QuickCashSettings.parse('0,-5,abc'), [50, 100, 200, 500]);
      expect(QuickCashSettings.encode([100.0, 50.5, 200.0]), '50.50,100,200');
    },
  );
}
