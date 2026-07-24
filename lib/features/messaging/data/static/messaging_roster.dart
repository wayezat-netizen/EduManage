/// Static (non-Supabase) roster mapping demo students to their class teacher,
/// and naming the single demo admin/front-office account.
///
/// Phase 2 replaces this with a real query: `classes.class_teacher_id` joined
/// through the student's `section_id`. Until then, this is the ONE file to
/// edit when demo accounts / class-teacher assignments change.
library;

/// studentId -> class teacher's id.
const Map<String, String> studentClassTeacherRoster = {
  'demo-student': 'demo-teacher-ayesha',
  'demo-student-ayeshanaeem': 'demo-teacher-wayez',
  'demo-student-wayezamir': 'demo-teacher-hafsa',
  'demo-student-hafsaeman': 'demo-teacher-ayesha',
};

/// The one "front office" admin every teacher's admin-chat tab talks to.
const String staticAdminId = 'demo-admin';
