/// Central registry of Hive box names + one-shot initialisation.
///
/// The app runs in offline/mock mode by default (no Supabase). To satisfy the
/// hard requirement that data survives closing/reopening the app, every mock
/// repository is backed by a Hive box (IndexedDB on web, a local file on
/// native). Boxes are opened once during bootstrap so repositories — which
/// Riverpod builds synchronously — can read them without awaiting.
library;

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Box names. One box per persisted collection; each stores JSON strings keyed
/// by entity id (see [JsonBoxStore]).
class HiveBoxes {
  const HiveBoxes._();

  /// Small key/value app state (schema versions, UI preferences). Not a
  /// collection — read through [AppMetaStore], never [JsonBoxStore].
  static const meta = 'app_meta';

  static const students = 'students';
  static const registrations = 'registrations';
  static const transfers = 'transfers';
  // NOTE: there is deliberately no `old_students` box. Old-student
  // registration writes through the students repository (see
  // `old_student_registration_page.dart`), so the box that used to be declared
  // and opened here held nothing and only cost a file handle on every launch.

  static const challans = 'challans';
  static const feePayments = 'fee_payments';
  static const feePlans = 'fee_plans';
  static const scholarships = 'scholarships';

  // Academics + communication. These were in-memory only, so a teacher's
  // marked attendance or entered marks vanished on restart while the Students
  // and Fees modules next to them remembered everything.
  static const attendance = 'attendance';
  static const exams = 'exams';
  static const examResults = 'exam_results';
  static const notices = 'notices';
  static const homework = 'homework';
  static const assessments = 'assessments';
  static const messageThreads = 'message_threads';
  static const messages = 'messages';
  static const smsMessages = 'sms_messages';
  static const subjects = 'subjects';

  /// Class Management Report sheets, keyed by class/month/subject.
  static const classManagementReports = 'class_management_reports';

  /// Exams & Assessments evaluation sheets (Class Performance, Homework, Quiz,
  /// Final Marks, Term Remarks), keyed by class/term/subject/assessment.
  static const evaluationMarks = 'evaluation_marks';

  /// Monthly teacher remarks, one entry per class + report period.
  static const teacherRemarks = 'teacher_remarks';

  /// Academic terms, when the school database has none to serve.
  static const terms = 'terms';

  /// Examination extras with no deployed table — board groups + registry,
  /// Cambridge enrolments, merit points, extra classes, syllabus entries.
  static const boardGroups = 'board_groups';
  static const boardRegistry = 'board_registry';
  static const cambridgeEnrollments = 'cambridge_enrollments';
  static const meritPoints = 'merit_points';
  static const extraClasses = 'extra_classes';
  static const syllabus = 'syllabus';

  /// Per-curriculum exam subject catalogue (subject + total marks).
  static const examSubjects = 'exam_subjects';

  static const all = <String>[
    meta,
    students,
    registrations,
    transfers,
    challans,
    feePayments,
    feePlans,
    scholarships,
    attendance,
    exams,
    examResults,
    notices,
    homework,
    assessments,
    messageThreads,
    messages,
    smsMessages,
    subjects,
    classManagementReports,
    evaluationMarks,
    teacherRemarks,
    terms,
    boardGroups,
    boardRegistry,
    cambridgeEnrollments,
    meritPoints,
    extraClasses,
    syllabus,
    examSubjects,
  ];
}

/// Typed accessors over the small [HiveBoxes.meta] key/value box.
///
/// Reads are synchronous (the box is opened during bootstrap), so constructors
/// and Riverpod builders can consult it without an `await`.
class AppMetaStore {
  const AppMetaStore._();

  /// Null when the meta box could not be opened — every accessor below then
  /// falls back to its default rather than throwing, so a storage failure
  /// costs preferences, not the app.
  static Box<String>? get _box =>
      Hive.isBoxOpen(HiveBoxes.meta) ? Hive.box<String>(HiveBoxes.meta) : null;

  static String? getString(String key) => _box?.get(key);

  static Future<void> setString(String key, String value) async =>
      _box?.put(key, value);

  static int getInt(String key, {int fallback = 0}) =>
      int.tryParse(_box?.get(key) ?? '') ?? fallback;

  static Future<void> setInt(String key, int value) async =>
      _box?.put(key, value.toString());

  static bool getBool(String key, {bool fallback = false}) =>
      switch (_box?.get(key)) {
        'true' => true,
        'false' => false,
        _ => fallback,
      };

  static Future<void> setBool(String key, {required bool value}) async =>
      _box?.put(key, value.toString());
}

/// Whether local persistence came up. False means the app is running fine but
/// nothing entered this session will survive a restart — surfaced to the user
/// rather than letting them discover it by losing a day's work.
bool get storageAvailable => _storageAvailable;
bool _storageAvailable = false;

/// Initialise Hive and open every box. Call once in `main()` before `runApp`.
///
/// Never throws. A failure here used to propagate out of `main()` before
/// `runApp`, so a corrupt box, a full disk, or IndexedDB being blocked (web
/// private browsing) left the user staring at a permanently blank screen —
/// despite this file promising the app always runs.
///
/// Recovery is per-box: a box that cannot be opened is deleted and reopened
/// once, since an unreadable box is already unusable data. If even that fails
/// the app continues in memory-only mode, and repositories fall back to their
/// seeds because [Hive.isBoxOpen] is false.
Future<void> initHive() async {
  try {
    await Hive.initFlutter();
  } catch (e, s) {
    debugPrint('Hive init failed — running without local persistence: $e\n$s');
    _storageAvailable = false;
    return;
  }

  var opened = 0;
  for (final name in HiveBoxes.all) {
    if (Hive.isBoxOpen(name)) {
      opened++;
      continue;
    }
    try {
      await Hive.openBox<String>(name);
      opened++;
    } catch (e) {
      debugPrint('Could not open box "$name" ($e) — rebuilding it.');
      try {
        await Hive.deleteBoxFromDisk(name);
        await Hive.openBox<String>(name);
        opened++;
      } catch (e2) {
        debugPrint('Box "$name" is unavailable this session: $e2');
      }
    }
  }
  // Only a full set counts: a repository whose box is missing would throw at
  // construction, so partial availability must not be reported as healthy.
  _storageAvailable = opened == HiveBoxes.all.length;
}
