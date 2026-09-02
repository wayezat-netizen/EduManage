import 'package:edumanage/features/students/data/imports/student_enrollment_csv_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = StudentEnrollmentCsvParser();

  test('reads the supplied workbook style and converts roman class numbers', () {
    final rows = parser.parse('''School Name,,
CLASS VI,,
S.NO,NAME,FATHER NAME
1,Aiman,Abdul Shakoor
2,"Ayeza, Arain",Waheed Ali
CLASS VII,,
S.NO,NAME,FATHER NAME
1,Sana,Ahmed
''');

    expect(rows.length, 3);
    expect(rows.first.classLabel, 'Class 6');
    expect(rows[1].fullName, 'Ayeza, Arain');
    expect(rows.last.classLabel, 'Class 7');
  });

  test('reads normalized csv headers', () {
    final rows = parser.parse('class,roll_no,name,father_name\nClass 8,12,Ali,Rashid\n');
    expect(rows.single.fullName, 'Ali');
    expect(rows.single.classLabel, 'Class 8');
  });

  test('keeps the section letter from a supplied campus workbook heading', () {
    final rows = parser.parse('CLASS IX B,,\nS.NO,NAME,FATHER NAME\n1,Noor,Akram\n');

    expect(rows.single.classLabel, 'Class 9');
    expect(rows.single.sectionLabel, 'B');
  });
}
