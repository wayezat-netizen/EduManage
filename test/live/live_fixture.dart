/// Resolves the real people and classes the live scenarios run against.
///
/// Nothing here is hardcoded to a uuid. The three logins in `credentials.json`
/// are the only input; who they are, what the teacher teaches and which section
/// the student sits in are all read back from the database at run time. That
/// keeps the suite working when the school's roster changes, and it means the
/// resolution itself is under test — a teacher whose profile no longer maps to
/// a staff row fails here, loudly, instead of silently testing nothing.
library;

import 'live_env.dart';

class LiveFixture {
  LiveFixture({
    required this.schoolId,
    required this.adminProfileId,
    required this.teacherProfileId,
    required this.teacherStaffId,
    required this.teacherName,
    required this.teacherSectionIds,
    required this.studentProfileId,
    required this.studentId,
    required this.studentName,
    required this.studentSectionId,
    required this.studentSectionName,
    required this.taughtSubject,
    required this.foreignSectionId,
    required this.foreignSectionName,
  });

  final String schoolId;
  final String adminProfileId;

  /// The teacher's `profiles.id`. This — not the staff id — is what `homework`,
  /// `assessment_items` and `teacher_remarks` store as `teacher_id`.
  final String teacherProfileId;

  /// The teacher's `staff.id`, which is what `teacher_subject_assignments` and
  /// `timetable_slots` key on. The two ids are routinely confused; the fixture
  /// carries both so a test never has to guess.
  final String teacherStaffId;
  final String teacherName;

  /// Every section this teacher is assigned to.
  final Set<String> teacherSectionIds;

  final String studentProfileId;
  final String studentId;
  final String studentName;

  /// The section the student is enrolled in — required to be one the teacher
  /// also teaches, which is what makes a single write observable from both
  /// portals.
  final String studentSectionId;
  final String studentSectionName;

  /// A subject the teacher is actually awarded for [studentSectionId].
  final String taughtSubject;

  /// A section the teacher does NOT teach and the student is NOT in — the
  /// negative case every scoping assertion needs.
  final String foreignSectionId;
  final String foreignSectionName;
}

/// Reads the fixture out of the live database, each fact through the session of
/// the role that would really be reading it.
Future<LiveFixture> resolveLiveFixture(LivePortals portals) async {
  // ── The student: who they are and which section they sit in ──
  final studentUser = portals.student.auth.currentUser!;
  final studentProfile = await portals.student
      .from('profiles')
      .select('id, school_id, full_name, role, student_id')
      .eq('id', studentUser.id)
      .single();
  if ('${studentProfile['role']}' != 'student') {
    throw StateError(
      'The "student" login is role ${studentProfile['role']}, not student.',
    );
  }
  final studentId = '${studentProfile['student_id']}';
  final studentRow = await portals.student
      .from('students')
      .select('id, full_name, section_id')
      .eq('id', studentId)
      .single();
  final studentSectionId = '${studentRow['section_id']}';

  // ── The teacher: staff row + everything they are assigned to ──
  final teacherUser = portals.teacher.auth.currentUser!;
  final teacherProfile = await portals.teacher
      .from('profiles')
      .select('id, school_id, full_name, role')
      .eq('id', teacherUser.id)
      .single();
  if ('${teacherProfile['role']}' != 'teacher') {
    throw StateError(
      'The "teacher" login is role ${teacherProfile['role']}, not teacher.',
    );
  }
  final staffRow = await portals.teacher
      .from('staff')
      .select('id, full_name')
      .eq('profile_id', teacherUser.id)
      .maybeSingle();
  if (staffRow == null) {
    // Not a test-setup problem to paper over: a teacher with no staff row has
    // no assignments, so every teacher-scoped screen in the app is empty.
    throw StateError(
      'No staff row is linked to the teacher profile ${teacherUser.id}. '
      'The teacher portal cannot resolve its own identity in this state.',
    );
  }
  final teacherStaffId = '${staffRow['id']}';

  final assignments = await portals.teacher
      .from('teacher_subject_assignments')
      .select('class_id, class_name, subject_name')
      .eq('staff_id', teacherStaffId)
      .isFilter('deleted_at', null);
  final teacherSectionIds = {for (final a in assignments) '${a['class_id']}'};

  if (!teacherSectionIds.contains(studentSectionId)) {
    throw StateError(
      'The teacher login does not teach the student login\'s section '
      '($studentSectionId). Pick a pair that overlaps, or the cross-portal '
      'scenarios cannot observe one write from both sides.',
    );
  }
  final taughtSubject =
      '${assignments.firstWhere((a) => '${a['class_id']}' == studentSectionId)['subject_name']}';

  // ── The negative case: a section neither of them is attached to ──
  final adminUser = portals.admin.auth.currentUser!;
  final adminProfile = await portals.admin
      .from('profiles')
      .select('id, school_id, role')
      .eq('id', adminUser.id)
      .single();
  if ('${adminProfile['role']}' != 'admin') {
    throw StateError(
      'The "admin" login is role ${adminProfile['role']}, not admin.',
    );
  }

  final allSections = await portals.admin
      .from('sections')
      .select('id, name')
      .isFilter('deleted_at', null);
  final foreign = allSections.firstWhere(
    (s) => !teacherSectionIds.contains('${s['id']}'),
    orElse: () => throw StateError(
      'Every section in the school is assigned to this teacher, so there is no '
      'negative case to test scoping against.',
    ),
  );

  final studentSection = await portals.admin
      .from('sections')
      .select('name')
      .eq('id', studentSectionId)
      .single();

  return LiveFixture(
    schoolId: '${teacherProfile['school_id']}',
    adminProfileId: adminUser.id,
    teacherProfileId: teacherUser.id,
    teacherStaffId: teacherStaffId,
    teacherName: '${staffRow['full_name']}',
    teacherSectionIds: teacherSectionIds,
    studentProfileId: studentUser.id,
    studentId: studentId,
    studentName: '${studentRow['full_name']}',
    studentSectionId: studentSectionId,
    studentSectionName: '${studentSection['name']}',
    taughtSubject: taughtSubject,
    foreignSectionId: '${foreign['id']}',
    foreignSectionName: '${foreign['name']}',
  );
}
