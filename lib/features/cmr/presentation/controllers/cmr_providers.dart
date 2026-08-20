/// Class Management Report wiring.
///
/// The sheet is read/written through the school database when Supabase is live
/// and a school user is signed in, and through the Hive-backed offline store
/// otherwise — the same rule the rest of the app uses, so a CMR never
/// half-lives in two backends.
///
/// Everything the pickers offer comes from data that already exists elsewhere
/// in the app: classes from the Students module's class list, subjects from the
/// staff/subject catalogue, teachers from the Staff module, and the class
/// roster from the shared roster. Nothing here invents rows.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart'
    as students;
import '../../../teachers/domain/entities/staff.dart';
import '../../../teachers/domain/staff_options.dart';
import '../../../teachers/presentation/controllers/staff_list_controller.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../data/repositories/mock/hive_cmr_repository.dart';
import '../../data/repositories/supabase_cmr_repository.dart';
import '../../domain/entities/cmr_record.dart';
import '../../domain/repositories/cmr_repository.dart';

final cmrRepositoryProvider = Provider<CmrRepository>((ref) {
  final offline = HiveCmrRepository();
  if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
  final client = ref.watch(supabaseClientProvider);
  // Without a session every read is RLS-blocked and every write is rejected,
  // so an unauthenticated run belongs on the offline store.
  if (client.auth.currentUser == null) return offline;
  return SupabaseCmrRepository(client);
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

/// The class list for the picker — real `sections` rows when the roster is
/// remote, the shared seeded classes otherwise.
final cmrClassOptionsProvider = students.classesListProvider;

/// The roster of the selected class.
///
/// Prefers the Students module (the real, remote-first roster). Falls back to
/// the shared attendance roster for classes that module has no rows for — the
/// same source Attendance, Exams and the student directory already read, not
/// invented students.
final cmrClassRosterProvider = FutureProvider.autoDispose
    .family<List<CmrStudent>, String>((ref, classId) async {
      if (classId.isEmpty) return const [];
      final all = await ref.watch(students.studentsProvider.future);
      final className = _classNameFor(classId);
      final matched = <Student>[
        for (final s in all)
          if (s.classId == classId ||
              (className != null && s.className == className))
            s,
      ];
      if (matched.isNotEmpty) {
        matched.sort((a, b) => _rollOrder(a.rollNumber, b.rollNumber));
        return [
          for (final s in matched)
            CmrStudent(
              id: s.id,
              name: s.fullName,
              rollNo: s.rollNumber ?? '',
            ),
        ];
      }
      final seeded = roster.seedRosters()[classId] ?? const [];
      return [
        for (final r in seeded)
          CmrStudent(id: r.studentId, name: r.studentName, rollNo: r.rollNo),
      ];
    });

String? _classNameFor(String classId) {
  for (final c in roster.seedClasses) {
    if (c.id == classId) return c.name;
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

/// Teaching staff, for the "Teacher Name" picker.
final cmrTeacherOptionsProvider = FutureProvider.autoDispose<List<Staff>>((
  ref,
) async {
  final all = await ref.watch(staffListControllerProvider.future);
  return [
    for (final s in all)
      // Same rule the Teachers list uses: active staff whose post is not one
      // of the non-teaching posts.
      if (s.isActive && !NonTeachingPostOptions.values.contains(s.post)) s,
  ]..sort((a, b) => a.fullName.compareTo(b.fullName));
});

/// The saved rows for one sheet. Keyed by the sheet identity so switching
/// class/month/subject loads that sheet rather than reusing the last one.
final cmrSheetProvider = FutureProvider.autoDispose
    .family<List<CmrRecord>, CmrSheetKey>((ref, key) async {
      if (key.classId.isEmpty || key.month.isEmpty) return const [];
      return ref.watch(cmrRepositoryProvider).fetchSheet(key);
    });

/// Subject names for the picker.
///
/// Reuses the Staff module's catalogue, which already resolves to real
/// `subjects` rows when the school database is live and to the shared offline
/// list otherwise — so the CMR never carries its own subject list.
final cmrSubjectOptionsProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final rows = await ref.watch(subjectOptionsProvider.future);
  final names = <String>{
    for (final r in rows)
      if ((r['name'] as String?)?.trim().isNotEmpty ?? false)
        (r['name'] as String).trim(),
  }.toList()..sort();
  return names;
});
