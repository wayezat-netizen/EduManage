/// Class Management Report wiring.
///
/// The sheet is read/written through the school database when Supabase is live,
/// a school user is signed in AND the table actually answers; otherwise through
/// the Hive-backed offline store. See [RemoteFirstCmrRepository].
///
/// Everything the pickers offer comes from data that already exists elsewhere
/// in the app: classes from the Students module's class list, teachers and
/// their subject/class assignments from the Staff module, and the class roster
/// from the shared roster. Nothing here invents rows.
///
/// The pickers cascade: **class → teacher → subject → month**. Choosing a class
/// narrows the teachers to the ones assigned to it, and choosing a teacher
/// narrows the subjects to the ones they are awarded for that class.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart'
    as students;
import '../../../teachers/domain/entities/staff.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/domain/staff_options.dart';
import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../../teachers/presentation/controllers/staff_list_controller.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../data/repositories/mock/hive_cmr_repository.dart';
import '../../data/repositories/remote_first_cmr_repository.dart';
import '../../data/repositories/supabase_cmr_repository.dart';
import '../../domain/entities/cmr_record.dart';
import '../../domain/repositories/cmr_repository.dart';

final cmrRepositoryProvider = Provider<CmrRepository>((ref) {
  final offline = HiveCmrRepository();
  if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
  final client = ref.watch(supabaseClientProvider);
  return RemoteFirstCmrRepository(
    SupabaseCmrRepository(client),
    offline,
    sessionKey: () => client.auth.currentUser?.id,
  );
});

/// Whether the sheet is being kept in the school database. Drives the note on
/// the page, so the user is never misled about where their work is stored.
final cmrIsRemoteProvider = FutureProvider.autoDispose<bool>((ref) async {
  final repo = ref.watch(cmrRepositoryProvider);
  if (repo is! RemoteFirstCmrRepository) return false;
  return repo.isRemote;
});

/// One student as the CMR sheet needs them: identity plus the roll number
/// printed in the left-hand column.
class CmrStudent {
  const CmrStudent({
    required this.id,
    required this.name,
    required this.rollNo,
  });

  final String id;
  final String name;
  final String rollNo;
}

/// A teacher as the picker offers them.
class CmrTeacher {
  const CmrTeacher({required this.id, required this.name});

  final String id;
  final String name;
}

/// The class list for the picker — real `sections` rows when the roster is
/// remote, the shared seeded classes otherwise.
final cmrClassOptionsProvider = students.classesListProvider;

// ── Teacher / subject assignments ─────────────────────────────────────────

/// Active teaching staff.
final _teachingStaffProvider = FutureProvider.autoDispose<List<Staff>>((
  ref,
) async {
  List<Staff> all;
  try {
    all = await ref.watch(staffListControllerProvider.future);
  } catch (_) {
    return const [];
  }
  return [
    for (final s in all)
      // Same rule the Teachers list uses: active staff whose post is not one
      // of the non-teaching posts.
      if (s.isActive &&
          !NonTeachingPostOptions.values.contains(s.post) &&
          s.fullName.trim().isNotEmpty)
        s,
  ]..sort((a, b) => a.fullName.compareTo(b.fullName));
});

/// Every teaching assignment in the school.
///
/// The repository only exposes a per-staff fetch, so this fans out over the
/// teaching staff rather than adding a second query path. A teacher whose
/// assignments cannot be read contributes nothing instead of failing the whole
/// picker.
final cmrAssignmentsProvider =
    FutureProvider.autoDispose<List<TeacherAssignment>>((ref) async {
      final staff = await ref.watch(_teachingStaffProvider.future);
      if (staff.isEmpty) return const [];
      final repo = ref.watch(staffRepositoryProvider);
      final results = await Future.wait([
        for (final s in staff)
          repo
              .fetchAssignments(s.id)
              .then<List<TeacherAssignment>>(
                (r) => r.getOrElse((_) => const <TeacherAssignment>[]),
              )
              .catchError((_) => const <TeacherAssignment>[]),
      ]);
      return [for (final list in results) ...list];
    });

/// The teachers who teach the given class.
///
/// Falls back to all active teaching staff when the class has no assignments on
/// file — a school that has not filled in its assignment table must still be
/// able to record a report, rather than facing an empty dropdown.
final cmrClassTeachersProvider = FutureProvider.autoDispose
    .family<List<CmrTeacher>, ({String classId, String className})>((
      ref,
      arg,
    ) async {
      final staff = await ref.watch(_teachingStaffProvider.future);
      final assignments = await ref.watch(cmrAssignmentsProvider.future);
      final byId = {for (final s in staff) s.id: s};

      final matchedIds = <String>{
        for (final a in assignments)
          if (a.coversClass(arg.classId, arg.className)) a.staffId,
      };
      final matched = <CmrTeacher>[
        for (final id in matchedIds)
          if (byId[id] != null) CmrTeacher(id: id, name: byId[id]!.fullName),
      ]..sort((a, b) => a.name.compareTo(b.name));
      if (matched.isNotEmpty) return matched;

      final all = <CmrTeacher>[
        for (final s in staff) CmrTeacher(id: s.id, name: s.fullName),
      ];
      if (all.isNotEmpty) return all;

      // Last resort: the signed-in user, so the sheet can still be stamped and
      // saved on a school whose Staff module is empty or unreadable.
      final me = ref.watch(authControllerProvider).valueOrNull;
      final name = me?.fullName.trim() ?? '';
      if (name.isEmpty) return const [];
      return [CmrTeacher(id: me!.id, name: name)];
    });

/// What a signed-in teacher is allowed to report on: themselves, the classes
/// they teach, and the subjects they are awarded for each of those classes.
///
/// Only ever non-null for [AppRole.teacher]; admin keeps the full four-step
/// selection it has always had.
class CmrTeacherScope {
  const CmrTeacherScope({
    required this.teacherId,
    required this.teacherName,
    required this.classes,
    required this.subjectsByClassId,
  });

  final String teacherId;
  final String teacherName;

  /// The class rows this teacher may pick, in the same `{id, name}` shape the
  /// page's class dropdown already consumes.
  final List<Map<String, dynamic>> classes;

  final Map<String, Set<String>> subjectsByClassId;

  List<String> subjectsFor(String classId) =>
      (subjectsByClassId[classId] ?? const <String>{}).toList()..sort();
}

/// The logged-in teacher's CMR scope, or null for every other role.
final cmrTeacherScopeProvider = FutureProvider.autoDispose<CmrTeacherScope?>((
  ref,
) async {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user == null || user.role != AppRole.teacher) return null;

  final staff = await ref.watch(currentStaffProvider.future);
  // A teacher with no staff row still gets locked to themselves — they must
  // never be handed the whole school's dropdown as a fallback.
  final teacherId = staff?.id ?? user.id;
  final teacherName = (staff?.fullName ?? user.fullName).trim();

  var assignments = const <TeacherAssignment>[];
  try {
    final result = await ref
        .watch(staffRepositoryProvider)
        .fetchAssignments(teacherId);
    assignments = result.getOrElse((_) => const []);
  } catch (_) {
    assignments = const [];
  }

  final options = await _orEmptyRows(
    () => ref.watch(cmrClassOptionsProvider.future),
  );

  // Match the school's real class rows against the teacher's assignments, so
  // the sheet is always keyed by the same class id the rest of the app uses.
  final classes = <Map<String, dynamic>>[];
  final subjectsByClassId = <String, Set<String>>{};
  for (final row in options) {
    final id = '${row['id']}';
    final name = '${row['name']}';
    final mine = [
      for (final a in assignments)
        if (a.coversClass(id, name)) a,
    ];
    if (mine.isEmpty) continue;
    classes.add(row);
    subjectsByClassId[id] = {
      for (final a in mine)
        if (a.subjectName.trim().isNotEmpty) a.subjectName.trim(),
    };
  }

  return CmrTeacherScope(
    teacherId: teacherId,
    teacherName: teacherName,
    classes: classes,
    subjectsByClassId: subjectsByClassId,
  );
});

Future<List<Map<String, dynamic>>> _orEmptyRows(
  Future<List<Map<String, dynamic>>> Function() run,
) async {
  try {
    return await run();
  } catch (_) {
    return const [];
  }
}

/// Whether the teachers on offer for a class are that class's real assignees
/// (true) or the whole staff list because nothing was assigned (false). The
/// page says which, so an unfiltered list is never mistaken for a filtered one.
final cmrClassHasAssignmentsProvider = FutureProvider.autoDispose
    .family<bool, ({String classId, String className})>((ref, arg) async {
      final assignments = await ref.watch(cmrAssignmentsProvider.future);
      return assignments.any(
        (a) => a.coversClass(arg.classId, arg.className),
      );
    });

/// The subjects a teacher is awarded for a class.
///
/// Falls back to the school's whole subject catalogue when that teacher has no
/// assignment for the class on file, so the picker is never a dead end.
final cmrTeacherSubjectsProvider = FutureProvider.autoDispose
    .family<
      List<String>,
      ({String classId, String className, String teacherId})
    >((ref, arg) async {
      final assignments = await ref.watch(cmrAssignmentsProvider.future);
      final mine = <String>{
        for (final a in assignments)
          if (a.staffId == arg.teacherId &&
              a.coversClass(arg.classId, arg.className) &&
              a.subjectName.trim().isNotEmpty)
            a.subjectName.trim(),
      };
      if (mine.isNotEmpty) return mine.toList()..sort();
      return ref.watch(cmrSubjectCatalogueProvider.future);
    });

/// Every subject name the school knows about.
///
/// Reuses the Staff module's catalogue, which resolves to real `subjects` rows
/// when the school database is live and to the shared offline list otherwise.
/// The union with [offlineSubjectNames] is deliberate: a live school whose
/// `subjects` table is still empty would otherwise get an empty dropdown and no
/// way to open a sheet at all.
final cmrSubjectCatalogueProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  var rows = const <Map<String, dynamic>>[];
  try {
    rows = await ref.watch(subjectOptionsProvider.future);
  } catch (_) {
    rows = const [];
  }
  final names = <String>{
    for (final r in rows)
      if ((r['name'] as String?)?.trim().isNotEmpty ?? false)
        (r['name'] as String).trim(),
  };
  if (names.isEmpty) names.addAll(offlineSubjectNames);
  return names.toList()..sort();
});

// ── Roster ────────────────────────────────────────────────────────────────

/// The roster of the selected class — the Students module, which is the real
/// remote-first roster every other module reads.
///
/// A class with no students returns empty and the sheet shows its empty state.
/// There used to be a fallback to the offline `seedRosters()` here, which meant
/// a class the database says is empty was filled with seeded pupils; a teacher
/// then wrote a report about students who are not in their class.
final cmrClassRosterProvider = FutureProvider.autoDispose
    .family<List<CmrStudent>, String>((ref, classId) async {
      if (classId.isEmpty) return const [];
      final all = await ref.watch(students.studentsProvider.future);
      final className = await _classNameFor(ref, classId);
      final matched = <Student>[
        for (final s in all)
          if (s.classId == classId ||
              (className != null && s.className == className))
            s,
      ];
      matched.sort((a, b) => _rollOrder(a.rollNumber, b.rollNumber));
      return [
        for (final s in matched)
          CmrStudent(id: s.id, name: s.fullName, rollNo: s.rollNumber ?? ''),
      ];
    });

/// The display name of a class id, from the live class catalogue.
///
/// Students whose row carries the class *name* but not its id still match, which
/// is why this exists — it used to read the offline seed list, so a live class
/// resolved to no name and those students were dropped from the sheet.
Future<String?> _classNameFor(Ref ref, String classId) async {
  final options = await ref.watch(cmrClassOptionsProvider.future);
  for (final option in options) {
    if ('${option['id']}' == classId) return '${option['name']}';
  }
  return null;
}

/// Roll numbers are mixed text/number ("G1-02"); compare the trailing number
/// when both have one so 10 sorts after 9, and fall back to plain text order.
int _rollOrder(String? a, String? b) {
  final x = a ?? '';
  final y = b ?? '';
  final nx = int.tryParse(RegExp(r'(\d+)$').firstMatch(x)?.group(1) ?? '');
  final ny = int.tryParse(RegExp(r'(\d+)$').firstMatch(y)?.group(1) ?? '');
  if (nx != null && ny != null && nx != ny) return nx.compareTo(ny);
  return x.compareTo(y);
}

/// The saved rows for one sheet. Keyed by the sheet identity so switching
/// class/month/subject loads that sheet rather than reusing the last one.
final cmrSheetProvider = FutureProvider.autoDispose
    .family<List<CmrRecord>, CmrSheetKey>((ref, key) async {
      if (key.classId.isEmpty || key.month.isEmpty) return const [];
      return ref.watch(cmrRepositoryProvider).fetchSheet(key);
    });
