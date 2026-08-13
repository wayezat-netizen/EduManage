/// Every module that a user can enter data into must still have that data after
/// the app is closed and reopened. Constructing a second repository over the
/// same boxes is exactly what relaunching does.
library;

import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/in_memory_attendance_repository.dart';
import 'package:edumanage/features/exams/data/repositories/mock/in_memory_exam_repository.dart';
import 'package:edumanage/features/exams/data/repositories/mock/in_memory_mark_repository.dart';
import 'package:edumanage/features/exams/domain/entities/mark.dart';
import 'package:edumanage/features/homework/data/repositories/mock/in_memory_homework_repository.dart';
import 'package:edumanage/features/messaging/data/repositories/mock/in_memory_sms_repository.dart';
import 'package:edumanage/features/notices/data/repositories/mock/in_memory_notice_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

/// Lets the write-behind persistence land before the "restart".
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 40));

void main() {
  useHiveTestBoxes();

  test('marked attendance survives a restart', () async {
    final classId =
        (await InMemoryAttendanceRepository().teacherClasses())
            .getOrElse((_) => [])
            .first
            .id;
    final date = DateTime(2026, 5, 12);

    final before = InMemoryAttendanceRepository();
    final roster = (await before.rosterForClass(classId: classId, date: date))
        .getOrElse((_) => []);
    await before.saveAttendance(
      classId: classId,
      date: date,
      entries: [
        roster.first.copyWith(status: AttendanceStatus.absent),
        ...roster.skip(1),
      ],
    );
    await _settle();

    final after = (await InMemoryAttendanceRepository().rosterForClass(
      classId: classId,
      date: date,
    )).getOrElse((_) => []);
    expect(after.first.status, AttendanceStatus.absent);
  });

  test('entered marks survive a restart', () async {
    const examId = 'exam-persist-check';
    await InMemoryMarkRepository().saveMarks(const [
      Mark(
        examId: examId,
        studentId: 'std-01',
        studentName: 'Persisted Student',
        subjectId: 'sub-math',
        marksObtained: 87,
      ),
    ]);
    await _settle();

    final after = (await InMemoryMarkRepository().fetchExamMarks(examId))
        .getOrElse((_) => []);
    expect(
      after.where((m) => m.studentId == 'std-01' && m.subjectId == 'sub-math'),
      hasLength(1),
    );
    expect(after.first.marksObtained, 87);
  });

  test('a created exam survives a restart', () async {
    final created = (await InMemoryExamRepository().createExam(
      curriculumType: CurriculumType.junior,
      classId: 'class-3a',
      className: 'Grade 3 - A',
      termName: 'Persist Term',
      name: 'Persist Exam',
      subjects: const [],
    )).getOrElse((f) => throw f);

    await _settle();
    final after = (await InMemoryExamRepository().fetchExams(
      CurriculumType.junior,
    )).getOrElse((_) => []);
    expect(after.map((e) => e.id), contains(created.id));
  });

  test('a posted notice survives a restart', () async {
    await InMemoryNoticeRepository().addNotice(
      title: 'Persisted Notice',
      body: 'Still here after a restart.',
      audience: 'all',
    );
    await _settle();

    final after = (await InMemoryNoticeRepository().fetchNotices())
        .getOrElse((_) => []);
    expect(after.where((n) => n.title == 'Persisted Notice'), hasLength(1));
  });

  test('assigned homework survives a restart', () async {
    await InMemoryHomeworkRepository().assign(
      teacherId: 'demo-teacher',
      classId: 'class-3a',
      className: 'Grade 3 - A',
      subjectName: 'Math',
      title: 'Persisted Homework',
      description: 'Exercise 4',
      dueDate: DateTime(2026, 6, 1),
    );
    await _settle();

    final after = (await InMemoryHomeworkRepository().fetchForClass('class-3a'))
        .getOrElse((_) => []);
    expect(after.where((h) => h.title == 'Persisted Homework'), hasLength(1));
  });

  test('the sent-SMS log survives a restart', () async {
    await InMemorySmsRepository().send(
      recipientGroup: 'Student',
      message: 'Persisted broadcast',
      recipientCount: 12,
    );
    await _settle();

    final after = await InMemorySmsRepository().fetchSent();
    expect(after.where((s) => s.message == 'Persisted broadcast'), hasLength(1));
  });
}
