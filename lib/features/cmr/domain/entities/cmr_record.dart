/// Domain entity — one student's row on a Class Management Report (CMR).
///
/// The CMR is the paper sheet a subject teacher fills in monthly: four monthly
/// tests, attendance, a presentation and an assignment/project (each a
/// total/obtained pair), then three yes-no judgements and a remark.
///
/// Pure Dart: no Flutter, no Supabase. Hand-written rather than freezed so the
/// module needs no codegen step.
library;

/// A total/obtained pair. Both sides are nullable: a blank cell on the sheet
/// means "not assessed", which is not the same as a zero.
class CmrScore {
  const CmrScore({this.total, this.obtained});

  final double? total;
  final double? obtained;

  bool get isEmpty => total == null && obtained == null;

  /// Percentage, or null when either half is missing or the total is zero.
  double? get percent {
    final t = total;
    final o = obtained;
    if (t == null || o == null || t <= 0) return null;
    return (o / t) * 100;
  }

  @override
  bool operator ==(Object other) =>
      other is CmrScore && other.total == total && other.obtained == obtained;

  @override
  int get hashCode => Object.hash(total, obtained);
}

/// How many monthly tests a CMR sheet carries. Fixed by the printed form.
const int cmrTestCount = 4;

class CmrRecord {
  CmrRecord({
    required this.id,
    required this.classId,
    required this.className,
    required this.month,
    required this.teacherName,
    required this.subjectName,
    required this.studentId,
    required this.studentName,
    this.schoolId = '',
    this.subjectId,
    this.rollNo = '',
    this.serialNo = 0,
    List<CmrScore>? tests,
    this.attendance = const CmrScore(),
    this.presentation = const CmrScore(),
    this.assignment = const CmrScore(),
    this.copyChecked,
    this.homeworkFair,
    this.responsive,
    this.remarks = '',
    this.updatedAt,
  }) : tests = _fixedTests(tests);

  /// Always exactly [cmrTestCount] entries, so every consumer can index the
  /// columns without a bounds check.
  static List<CmrScore> _fixedTests(List<CmrScore>? given) => List.unmodifiable([
    for (var i = 0; i < cmrTestCount; i++)
      (given != null && i < given.length) ? given[i] : const CmrScore(),
  ]);

  final String id;
  final String schoolId;
  final String classId;
  final String className;

  /// The reported month as `yyyy-MM`.
  final String month;
  final String teacherName;
  final String? subjectId;
  final String subjectName;
  final String studentId;
  final String studentName;
  final String rollNo;
  final int serialNo;

  final List<CmrScore> tests;
  final CmrScore attendance;
  final CmrScore presentation;
  final CmrScore assignment;

  /// Tri-state — null is "not judged yet", not a negative judgement.
  final bool? copyChecked;
  final bool? homeworkFair;
  final bool? responsive;
  final String remarks;
  final DateTime? updatedAt;

  /// True when the teacher has entered nothing at all for this student. Rows
  /// like this are not written, so an untouched sheet does not create noise.
  bool get isBlank =>
      tests.every((t) => t.isEmpty) &&
      attendance.isEmpty &&
      presentation.isEmpty &&
      assignment.isEmpty &&
      copyChecked == null &&
      homeworkFair == null &&
      responsive == null &&
      remarks.trim().isEmpty;

  /// Total obtained across the four monthly tests, or null when none were
  /// entered. Drives the sheet's summary column.
  double? get testsObtained {
    final entered = tests.where((t) => t.obtained != null);
    if (entered.isEmpty) return null;
    return entered.fold<double>(0, (sum, t) => sum + t.obtained!);
  }

  double? get testsTotal {
    final entered = tests.where((t) => t.total != null);
    if (entered.isEmpty) return null;
    return entered.fold<double>(0, (sum, t) => sum + t.total!);
  }

  double? get testsPercent {
    final t = testsTotal;
    final o = testsObtained;
    if (t == null || o == null || t <= 0) return null;
    return (o / t) * 100;
  }

  CmrRecord copyWith({
    List<CmrScore>? tests,
    CmrScore? attendance,
    CmrScore? presentation,
    CmrScore? assignment,
    bool? copyChecked,
    bool? homeworkFair,
    bool? responsive,
    String? remarks,
    String? teacherName,
    String? subjectId,
    String? subjectName,
    bool clearCopyChecked = false,
    bool clearHomeworkFair = false,
    bool clearResponsive = false,
  }) => CmrRecord(
    id: id,
    schoolId: schoolId,
    classId: classId,
    className: className,
    month: month,
    teacherName: teacherName ?? this.teacherName,
    subjectId: subjectId ?? this.subjectId,
    subjectName: subjectName ?? this.subjectName,
    studentId: studentId,
    studentName: studentName,
    rollNo: rollNo,
    serialNo: serialNo,
    tests: tests ?? this.tests,
    attendance: attendance ?? this.attendance,
    presentation: presentation ?? this.presentation,
    assignment: assignment ?? this.assignment,
    copyChecked: clearCopyChecked ? null : (copyChecked ?? this.copyChecked),
    homeworkFair: clearHomeworkFair ? null : (homeworkFair ?? this.homeworkFair),
    responsive: clearResponsive ? null : (responsive ?? this.responsive),
    remarks: remarks ?? this.remarks,
    updatedAt: updatedAt,
  );

  // ── JSON (the Hive offline store; the Supabase repo maps columns itself) ──

  static double? _num(Object? v) =>
      v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

  static bool? _bool(Object? v) => switch (v) {
    bool b => b,
    'true' => true,
    'false' => false,
    _ => null,
  };

  static CmrScore _score(Map<String, dynamic> j, String key) => CmrScore(
    total: _num(j['${key}_total']),
    obtained: _num(j['${key}_obtained']),
  );

  factory CmrRecord.fromJson(Map<String, dynamic> j) => CmrRecord(
    id: j['id'] as String,
    schoolId: j['school_id'] as String? ?? '',
    classId: j['class_id'] as String? ?? '',
    className: j['class_name'] as String? ?? '',
    month: j['month'] as String? ?? '',
    teacherName: j['teacher_name'] as String? ?? '',
    subjectId: j['subject_id'] as String?,
    subjectName: j['subject_name'] as String? ?? '',
    studentId: j['student_id'] as String? ?? '',
    studentName: j['student_name'] as String? ?? '',
    rollNo: j['roll_no']?.toString() ?? '',
    serialNo: (j['serial_no'] as num?)?.toInt() ?? 0,
    tests: [for (var i = 1; i <= cmrTestCount; i++) _score(j, 'test$i')],
    attendance: _score(j, 'attendance'),
    presentation: _score(j, 'presentation'),
    assignment: _score(j, 'assignment'),
    copyChecked: _bool(j['copy_checked']),
    homeworkFair: _bool(j['homework_fair']),
    responsive: _bool(j['responsive']),
    remarks: j['remarks'] as String? ?? '',
    updatedAt: DateTime.tryParse(j['updated_at'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'school_id': schoolId,
    'class_id': classId,
    'class_name': className,
    'month': month,
    'teacher_name': teacherName,
    'subject_id': subjectId,
    'subject_name': subjectName,
    'student_id': studentId,
    'student_name': studentName,
    'roll_no': rollNo,
    'serial_no': serialNo,
    for (var i = 1; i <= cmrTestCount; i++) ...{
      'test${i}_total': tests[i - 1].total,
      'test${i}_obtained': tests[i - 1].obtained,
    },
    'attendance_total': attendance.total,
    'attendance_obtained': attendance.obtained,
    'presentation_total': presentation.total,
    'presentation_obtained': presentation.obtained,
    'assignment_total': assignment.total,
    'assignment_obtained': assignment.obtained,
    'copy_checked': copyChecked,
    'homework_fair': homeworkFair,
    'responsive': responsive,
    'remarks': remarks,
    'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
  };
}

/// Which sheet a set of [CmrRecord]s belongs to. One value object so the
/// repository, providers and page all agree on what identifies a CMR.
class CmrSheetKey {
  const CmrSheetKey({
    required this.classId,
    required this.month,
    required this.subjectName,
  });

  final String classId;

  /// `yyyy-MM`.
  final String month;
  final String subjectName;

  @override
  bool operator ==(Object other) =>
      other is CmrSheetKey &&
      other.classId == classId &&
      other.month == month &&
      other.subjectName == subjectName;

  @override
  int get hashCode => Object.hash(classId, month, subjectName);

  @override
  String toString() => '$classId/$month/$subjectName';
}

/// Formats a [DateTime] as the `yyyy-MM` month key the CMR is stored under.
String cmrMonthKey(DateTime when) =>
    '${when.year}-${when.month.toString().padLeft(2, '0')}';

const _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// `2026-08` → `August 2026`. Returns the raw key if it is not a month.
String cmrMonthLabel(String key) {
  final parts = key.split('-');
  if (parts.length != 2) return key;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (year == null || month == null || month < 1 || month > 12) return key;
  return '${_monthNames[month - 1]} $year';
}
