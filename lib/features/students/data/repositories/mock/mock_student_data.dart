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
    id: 'sec-junior',
    name: 'Junior',
    curriculum: CurriculumType.junior,
  ),
  SectionRef(
    id: 'sec-middle',
    name: 'Middle',
    curriculum: CurriculumType.middle,
  ),
  SectionRef(
    id: 'sec-board',
    name: 'Board (SSC)',
    curriculum: CurriculumType.board,
  ),
  SectionRef(
    id: 'sec-cambridge',
    name: 'Cambridge',
    curriculum: CurriculumType.cambridge,
  ),
];

String _sectionIdForCurriculum(String curriculum) =>
    seedSections.firstWhere((s) => s.curriculum == curriculum).id;

String _sectionNameForCurriculum(String curriculum) =>
    seedSections.firstWhere((s) => s.curriculum == curriculum).name;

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
          sectionId: _sectionIdForCurriculum(curriculum),
          sectionName: _sectionNameForCurriculum(curriculum),
          gender: i.isEven ? 'Male' : 'Female',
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
