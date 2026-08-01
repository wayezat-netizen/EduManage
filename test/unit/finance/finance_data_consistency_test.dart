// Guardrail: the finance mock data must stay consistent with the shared
// attendance roster (the canonical Phase-1 student/class set the admin
// dashboard also reads). Every student/class a finance seed references must
// exist in that roster with the SAME name and class — so a student in
// Attendance/Dashboard is the SAME student in Finance. If someone edits one
// seed and not the other, this test fails.

import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/finance/data/repositories/mock/mock_finance_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Build the canonical lookups from the attendance roster.
  final classNameById = {for (final c in roster.seedClasses) c.id: c.name};
  final rosterStudentName = <String, String>{};
  final rosterStudentClass = <String, String>{};
  for (final entry in roster.seedRosters().entries) {
    for (final s in entry.value) {
      rosterStudentName[s.studentId] = s.studentName;
      rosterStudentClass[s.studentId] = classNameById[entry.key]!;
    }
  }

  void expectStudent(String id, String name, String className, String where) {
    expect(rosterStudentName[id], name,
        reason: '$where: student $id name must match the roster');
    expect(rosterStudentClass[id], className,
        reason: '$where: student $id class must match the roster');
  }

  test('finance directory is exactly the roster projection', () {
    expect(
      seedFinanceClasses().map((c) => '${c.id}|${c.name}').toSet(),
      classNameById.entries.map((e) => '${e.key}|${e.value}').toSet(),
    );
    for (final s in seedFinanceStudents()) {
      expectStudent(s.id, s.name, s.className, 'directory');
    }
    // Roster size sanity (10 students across 3 classes).
    expect(seedFinanceStudents().length, rosterStudentName.length);
  });

  test('every challan references a real roster student', () {
    for (final c in seedChallans()) {
      expectStudent(c.studentId, c.studentName, c.className, 'challan ${c.id}');
    }
  });

  test('every class plan targets a real roster class', () {
    for (final p in seedClassPlans()) {
      expect(classNameById[p.classId], p.className,
          reason: 'class plan ${p.id}: classId/className must match the roster');
    }
  });

  test('every student plan references a real roster student', () {
    for (final p in seedStudentPlans()) {
      expectStudent(p.studentId!, p.studentName!, p.className, 'plan ${p.id}');
    }
  });

  test('every scholarship references a real roster student', () {
    for (final s in seedScholarships()) {
      expectStudent(s.studentId, s.studentName, s.className, 'scholarship ${s.id}');
    }
  });

  test('New Classes and New Admission queues are non-empty (demoable)', () {
    // At least one class has no class-level plan (New Classes queue).
    final plannedClassIds = seedClassPlans().map((p) => p.classId).toSet();
    expect(
      classNameById.keys.any((id) => !plannedClassIds.contains(id)),
      isTrue,
      reason: 'at least one class must lack a plan for the New Classes queue',
    );
    // Specifically: the class holding std-05/06 is the one deliberately left
    // unplanned, and the classes holding std-01 and std-03 are the planned
    // ones. Asserted here rather than in the widget smoke test, where the
    // table's pagination can push a named class onto a later page.
    expect(plannedClassIds, contains(rosterClassIdOf('std-01')));
    expect(plannedClassIds, contains(rosterClassIdOf('std-03')));
    expect(plannedClassIds, isNot(contains(rosterClassIdOf('std-05'))));
    // At least one student has no student-level plan (New Admission queue).
    final plannedStudentIds = seedStudentPlans().map((p) => p.studentId).toSet();
    expect(
      rosterStudentName.keys.any((id) => !plannedStudentIds.contains(id)),
      isTrue,
      reason: 'at least one student must lack a plan for the New Admission queue',
    );
  });
}
