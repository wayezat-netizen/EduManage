/// Seed data for the Phase-1 in-memory students repository. The ENROLLED
/// students are derived from the shared roster (`mock_attendance_data.dart`) so
/// the admin Students section shows exactly the same people as Attendance,
/// Finance and Examination (same `std-01..18`, `cls-6a..al`). A handful of
/// EXITED students (graduated / expelled / frozen / rejected) are added locally
/// — they legitimately don't appear in the current class rosters — so the
/// status views (Graduated / Expelled / Freezed / Rejected) have data.
///
/// "Sections" here are the curriculum groupings (Junior / Middle / Board /
/// Cambridge), matching the Examination systems.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/student.dart';

/// Student lifecycle statuses used by the Students module + its status views.
class StudentStatus {
  const StudentStatus._();
  static const active = 'active';
  static const rejected = 'rejected';
  static const expelled = 'expelled';
  static const graduated = 'graduated';
  static const frozen = 'frozen';
}

/// A curriculum-based "section" (top-level grouping over classes).
class SectionRef {
  const SectionRef({
    required this.id,
    required this.name,
    required this.curriculum,
  });
  final String id;
  final String name;
  final String curriculum;
}

const seedSections = <SectionRef>[
  SectionRef(
    id: 'sec-girls-ece',
    name: 'Girls Campus - ECE',
    curriculum: CurriculumType.junior,
  ),
  SectionRef(
    id: 'sec-girls-primary',
    name: 'Girls Campus - Primary',
    curriculum: CurriculumType.junior,
  ),
  SectionRef(
    id: 'sec-girls-middle',
    name: 'Girls Campus - Middle',
    curriculum: CurriculumType.middle,
  ),
  SectionRef(
    id: 'sec-girls-ssc',
    name: 'Girls Campus - SSC',
    curriculum: CurriculumType.board,
  ),
  SectionRef(
    id: 'sec-girls-hssc',
    name: 'Girls Campus - HSSC',
    curriculum: CurriculumType.cambridge,
  ),
  SectionRef(
    id: 'sec-boys-middle-ssc',
    name: 'Boys Campus',
    curriculum: CurriculumType.middle,
  ),
];

String _sectionIdForClass(String classId, String curriculum) {
  if (classId.startsWith('b-')) {
    return 'sec-boys-middle-ssc';
  }
  if (classId.contains('ece')) return 'sec-girls-ece';
  if (classId.contains('class-1') ||
      classId.contains('class-2') ||
      classId.contains('class-3') ||
      classId.contains('class-4') ||
      classId.contains('class-5')) {
    return 'sec-girls-primary';
  }
  if (classId.contains('class-6') ||
      classId.contains('class-7') ||
      classId.contains('class-8')) {
    return 'sec-girls-middle';
  }
  if (classId.contains('class-9') || classId.contains('class-10')) {
    return 'sec-girls-ssc';
  }
  return 'sec-girls-hssc';
}

String _sectionNameForId(String sectionId) {
  final match = seedSections.where((s) => s.id == sectionId);
  return match.isNotEmpty ? match.first.name : 'Junior';
}

// A tiny deterministic guardian-name generator (Father Name), so the roster
// students get consistent guardian data without hand-writing 18 entries.
const _fathers = [
  'Khan',
  'Noor',
  'Raza',
  'Ali',
  'Ahmed',
  'Sheikh',
  'Malik',
  'Tariq',
  'Javed',
  'Iqbal',
  'Nadeem',
  'Anwar',
  'Aslam',
  'Bashir',
  'Yousuf',
  'Zafar',
  'Hussain',
  'Saleem',
];

/// The full student list: enrolled (from the roster) + exited (local history).
List<Student> seedStudents() {
  final classCurriculum = {
    for (final c in roster.seedClasses) c.id: c.curriculumType,
  };
  final classNames = {for (final c in roster.seedClasses) c.id: c.name};

  final students = <Student>[];
  var i = 0;
  roster.seedRosters().forEach((classId, rows) {
    final curriculum = classCurriculum[classId]!;
    final sectionId = _sectionIdForClass(classId, curriculum);
    final sectionName = _sectionNameForId(sectionId);
    for (final r in rows) {
      final parts = r.studentName.split(' ');
      students.add(
        Student(
          id: r.studentId,
          fullName: r.studentName,
          firstName: parts.first,
          lastName: parts.length > 1 ? parts.sublist(1).join(' ') : null,
          rollNumber: r.rollNo,
          registrationNumber: 'REG-${1000 + i}',
          classId: classId,
          className: classNames[classId],
          sectionId: sectionId,
          sectionName: sectionName,
          // Campus is the source of truth for the seeded demo roster too.
          // It must agree with the gender-appropriate names in attendance.
          gender: classId.startsWith('b-') ? 'Male' : 'Female',
          nationality: 'Pakistani',
          dateOfBirth: DateTime(2012 - (i % 6), (i % 12) + 1, (i % 27) + 1),
          admissionDate: DateTime(2023, (i % 12) + 1, (i % 27) + 1),
          entryTestDate: DateTime(2023, (i % 12) + 1, (i % 20) + 1),
          entryTestResult: 'PASS',
          marksPercent: 60 + (i * 7) % 40,
          status: StudentStatus.active,
          fatherName: 'Mr. ${_fathers[i % _fathers.length]}',
          fatherJob: i.isEven ? 'Business' : 'Service',
          motherName: 'Mrs. ${_fathers[(i + 3) % _fathers.length]}',
          guardianPhone: '0300-${(1000000 + i * 12345) % 9000000 + 1000000}',
          username: 'std${r.studentId}',
          credentialSet: true,
        ),
      );
      i++;
    }
  });

  // Exited students — not in any current class roster; drive the status views.
  students.addAll([
    Student(
      id: 'ex-grad-01',
      fullName: 'Kamran Javed',
      firstName: 'Kamran',
      lastName: 'Javed',
      rollNumber: 'G-2024-01',
      sectionId: 'sec-board',
      sectionName: 'Board (SSC)',
      gender: 'Male',
      status: StudentStatus.graduated,
      graduationYear: 2024,
      fatherName: 'Mr. Javed',
    ),
    Student(
      id: 'ex-left-01',
      fullName: 'Sana Riaz',
      firstName: 'Sana',
      lastName: 'Riaz',
      rollNumber: 'L-2025-03',
      sectionId: 'sec-middle',
      sectionName: 'Middle',
      gender: 'Female',
      status: StudentStatus.expelled,
      expulsionReason: 'JOINING ANOTHER INSTITUTE',
      fatherName: 'Mr. Riaz',
    ),
    Student(
      id: 'ex-froz-01',
      fullName: 'Hina Aslam',
      firstName: 'Hina',
      lastName: 'Aslam',
      rollNumber: 'F-2025-02',
      sectionId: 'sec-junior',
      sectionName: 'Junior',
      gender: 'Female',
      status: StudentStatus.frozen,
      freezeReason: 'FEE MATTER — TEMPORARY HOLD',
      fatherName: 'Mr. Aslam',
    ),
    Student(
      id: 'ex-rej-01',
      fullName: 'Owais Butt',
      firstName: 'Owais',
      lastName: 'Butt',
      rollNumber: 'R-2025-07',
      sectionId: 'sec-cambridge',
      sectionName: 'Cambridge',
      gender: 'Male',
      status: StudentStatus.rejected,
      fatherName: 'Mr. Butt',
    ),
  ]);

  return students;
}
