/// Dropdown option lists for the Staff / Add New Teacher form, transcribed from
/// the reference-site audit (§2). Pure Dart — no Flutter, no Supabase.
///
/// `post` stays an extensible string on the entity (plan §2 decision: not
/// hardcoded to 4 roles); these lists are just the known option set the form
/// offers, not a closed enum.
library;

/// Teaching posts, from the "All Teachers list" Post values (audit §2).
class TeacherPostOptions {
  const TeacherPostOptions._();
  static const values = <String>[
    'TEACHER',
    'VISITING TEACHER',
    'COORDINATOR',
    'VICE PRINCIPAL',
    'PRINCIPAL',
    'GUIDANCE VICE PRINCIPAL',
    'HOD',
  ];
}

/// Non-teaching staff posts (audit §2 "Non-teaching Staff"). "Staff" is a
/// broader entity than "Teacher"; these share the same Add/Edit/Left/Transfer
/// actions.
class NonTeachingPostOptions {
  const NonTeachingPostOptions._();
  static const values = <String>[
    'SECURITY',
    'TECHNICIAN',
    'GARDENER',
    'LIBRARIAN',
    'DIRECTOR',
    'RECEPTIONIST',
    'HOSTEL RECEPTIONIST',
    'HOSTEL SECRETARY',
    'HOSTEL COOK',
    'ELECTRICIAN',
    'JANITOR',
    "HEAD OF STUDENT'S DEVELOPMENT",
    'PUBLIC RELATIONS',
  ];
}

/// Combined post list offered by the form's Post dropdown.
class StaffPostOptions {
  const StaffPostOptions._();
  static const values = <String>[
    ...TeacherPostOptions.values,
    ...NonTeachingPostOptions.values,
  ];
}

/// Teacher Subject options (audit §2: "~30 options, includes CLASS TEACHER /
/// ASSISTANT TEACHER as pseudo-subjects"). The audit did not enumerate the full
/// ~30-subject list, so the two documented pseudo-subjects are listed first and
/// a representative academic-subject set follows — extend to match the reference
/// site's exact catalogue when confirmed.
class TeacherSubjectOptions {
  const TeacherSubjectOptions._();
  static const values = <String>[
    'CLASS TEACHER',
    'ASSISTANT TEACHER',
    'ENGLISH',
    'URDU',
    'MATHEMATICS',
    'PHYSICS',
    'CHEMISTRY',
    'BIOLOGY',
    'COMPUTER SCIENCE',
    'ISLAMIYAT',
    'PAKISTAN STUDIES',
    'SOCIAL STUDIES',
    'GENERAL SCIENCE',
    'HISTORY',
    'GEOGRAPHY',
    'ECONOMICS',
    'ACCOUNTING',
    'BUSINESS STUDIES',
    'ARABIC',
    'ART',
    'PHYSICAL EDUCATION',
  ];
}

/// Marital Status radio options (audit §2).
class MaritalStatusOptions {
  const MaritalStatusOptions._();
  static const single = 'Single';
  static const married = 'Married';
  static const values = <String>[single, married];
}

/// Gender radio options (audit §2).
class GenderOptions {
  const GenderOptions._();
  static const male = 'Male';
  static const female = 'Female';
  static const values = <String>[male, female];
}
