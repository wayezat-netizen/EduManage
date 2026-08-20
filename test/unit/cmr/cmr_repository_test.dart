// The CMR's save → reload contract, against the offline (Hive) store that the
// app falls back to whenever Supabase is not reachable.
//
// These are the guarantees the sheet depends on: what a teacher enters comes
// back byte-for-byte, re-saving a month edits the same rows instead of
// appending a second copy of the class, and clearing a row removes it.

import 'package:edumanage/features/cmr/data/repositories/mock/hive_cmr_repository.dart';
import 'package:edumanage/features/cmr/domain/entities/cmr_record.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

const _key = CmrSheetKey(
  classId: 'g-class-6',
  month: '2026-08',
  subjectName: 'English',
);

CmrRecord _row(
  String studentId, {
  double? t1Total,
  double? t1Obtained,
  bool? copyChecked,
  bool? homeworkFair,
  bool? responsive,
  String remarks = '',
  int serialNo = 1,
}) => CmrRecord(
  id: 'cmr-$studentId',
  classId: _key.classId,
  className: 'Class 6 (Girls)',
  month: _key.month,
  teacherName: 'Kaleem',
  subjectName: _key.subjectName,
  studentId: studentId,
  studentName: 'Student $studentId',
  rollNo: 'G6-0$serialNo',
  serialNo: serialNo,
  tests: [
    CmrScore(total: t1Total, obtained: t1Obtained),
    const CmrScore(),
    const CmrScore(),
    const CmrScore(),
  ],
  copyChecked: copyChecked,
  homeworkFair: homeworkFair,
  responsive: responsive,
  remarks: remarks,
);

void main() {
  useHiveTestBoxes();

  test('a saved sheet reloads with every value intact', () async {
    final repo = HiveCmrRepository();
    await repo.saveSheet(_key, [
      _row(
        's1',
        t1Total: 20,
        t1Obtained: 15,
        copyChecked: true,
        homeworkFair: false,
        responsive: true,
        remarks: 'No writing paper',
      ),
    ]);

    final back = await repo.fetchSheet(_key);
    expect(back, hasLength(1));
    final r = back.single;
    expect(r.studentId, 's1');
    expect(r.tests[0].total, 20);
    expect(r.tests[0].obtained, 15);
    expect(r.copyChecked, isTrue);
    expect(r.homeworkFair, isFalse);
    expect(r.responsive, isTrue);
    expect(r.remarks, 'No writing paper');
    expect(r.teacherName, 'Kaleem');
  });

  test('re-saving the same month edits the rows, never duplicates them', () async {
    final repo = HiveCmrRepository();
    await repo.saveSheet(_key, [_row('s1', t1Obtained: 15)]);
    await repo.saveSheet(_key, [_row('s1', t1Total: 20, t1Obtained: 18)]);

    final back = await repo.fetchSheet(_key);
    expect(back, hasLength(1));
    expect(back.single.tests[0].obtained, 18);
    expect(back.single.tests[0].total, 20);
  });

  test('a blank row is not stored, and clearing the sheet empties it', () async {
    final repo = HiveCmrRepository();
    await repo.saveSheet(_key, [
      _row('s1', t1Obtained: 15),
      _row('s2', serialNo: 2),
    ]);
    expect(await repo.fetchSheet(_key), hasLength(1));

    await repo.saveSheet(_key, [_row('s1'), _row('s2', serialNo: 2)]);
    expect(await repo.fetchSheet(_key), isEmpty);
  });

  test('sheets for different months and subjects do not collide', () async {
    final repo = HiveCmrRepository();
    const other = CmrSheetKey(
      classId: 'g-class-6',
      month: '2026-09',
      subjectName: 'English',
    );
    const otherSubject = CmrSheetKey(
      classId: 'g-class-6',
      month: '2026-08',
      subjectName: 'Mathematics',
    );

    await repo.saveSheet(_key, [_row('s1', t1Obtained: 15)]);
    await repo.saveSheet(other, [_row('s1', t1Obtained: 9)]);
    await repo.saveSheet(otherSubject, [_row('s1', t1Obtained: 3)]);

    expect((await repo.fetchSheet(_key)).single.tests[0].obtained, 15);
    expect((await repo.fetchSheet(other)).single.tests[0].obtained, 9);
    expect((await repo.fetchSheet(otherSubject)).single.tests[0].obtained, 3);
  });

  test('an unsaved sheet loads as empty rather than failing', () async {
    final repo = HiveCmrRepository();
    expect(
      await repo.fetchSheet(
        const CmrSheetKey(
          classId: 'never-used',
          month: '2026-01',
          subjectName: 'Urdu',
        ),
      ),
      isEmpty,
    );
  });

  test('rows come back in serial order, not id order', () async {
    final repo = HiveCmrRepository();
    await repo.saveSheet(_key, [
      _row('zz', t1Obtained: 1, serialNo: 3),
      _row('aa', t1Obtained: 2, serialNo: 1),
      _row('mm', t1Obtained: 3, serialNo: 2),
    ]);
    expect(
      (await repo.fetchSheet(_key)).map((r) => r.studentId),
      ['aa', 'mm', 'zz'],
    );
  });

  test('percentages are computed, and a missing half yields null', () {
    expect(const CmrScore(total: 20, obtained: 15).percent, 75);
    expect(const CmrScore(total: 0, obtained: 15).percent, isNull);
    expect(const CmrScore(obtained: 15).percent, isNull);

    final r = _row('s1', t1Total: 20, t1Obtained: 15);
    expect(r.testsTotal, 20);
    expect(r.testsObtained, 15);
    expect(r.testsPercent, 75);
  });

  test('the month key round-trips to a readable label', () {
    expect(cmrMonthKey(DateTime(2026, 8, 20)), '2026-08');
    expect(cmrMonthLabel('2026-08'), 'August 2026');
    expect(cmrMonthLabel('nonsense'), 'nonsense');
  });
}
