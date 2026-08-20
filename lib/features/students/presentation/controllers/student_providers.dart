/// Students module (admin) wiring.
///
/// The roster is read from the school database (`students` + `sections` +
/// `classes`) when Supabase is configured AND actually returns rows; otherwise
/// the offline seed is used, so every roster-driven module (Attendance,
/// Finance, Examination, Dashboard) keeps working. See
/// [RemoteFirstStudentRepository].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../data/repositories/mock/mock_registration_repository.dart';
import '../../data/repositories/mock/mock_student_data.dart';
import '../../data/repositories/mock/mock_student_repository.dart';
import '../../data/repositories/mock/mock_transfer_repository.dart';
import '../../data/repositories/remote_first_registration_repository.dart';
import '../../data/repositories/remote_first_student_repository.dart';
import '../../data/repositories/supabase/supabase_registration_repository.dart';
import '../../data/repositories/supabase/supabase_student_repository.dart';
import '../../domain/entities/registration.dart';
import '../../domain/entities/student.dart';
import '../../domain/entities/student_transfer.dart';
import '../../domain/repositories/registration_repository.dart';
import '../../domain/repositories/student_repository.dart';
import '../../domain/repositories/transfer_repository.dart';

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  final offline = MockStudentRepository();
  if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
  final client = ref.watch(supabaseClientProvider);
  // `isSignedIn` must be supplied here, not just declared: without it a school
  // whose `students` table is still empty falls back to the offline store and
  // every admission is written locally while the UI reports success.
  return RemoteFirstStudentRepository(
    SupabaseStudentRepository(client),
    offline,
    isSignedIn: () => client.auth.currentUser != null,
    sessionKey: () => client.auth.currentUser?.id,
  );
});

/// Whether the roster currently comes from the school database. Drives the
/// read-only Students behaviour required by Tasks.md §4 (no new admissions
/// against the seeded server roster).
final studentsAreRemoteProvider = FutureProvider<bool>((ref) async {
  final repo = ref.watch(studentRepositoryProvider);
  if (repo is! RemoteFirstStudentRepository) return false;
  return repo.isRemote;
});

/// Admission-pipeline repository (Stage-1 registrations + queue actions).
final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  final offline = MockRegistrationRepository();
  if (!AppConfig.isConfigured || !supabaseIsReady) return offline;
  final client = ref.watch(supabaseClientProvider);
  return RemoteFirstRegistrationRepository(
    SupabaseRegistrationRepository(client),
    offline,
    isSignedIn: () => client.auth.currentUser != null,
    sessionKey: () => client.auth.currentUser?.id,
  );
});

/// Every student (enrolled + exited). Non-autoDispose so an admission Approve
/// in another screen is reflected when the Students list is next read.
final studentsProvider = FutureProvider<List<Student>>((ref) async {
  return ref.watch(studentRepositoryProvider).getStudents();
});

/// All registrations for the Admission queue.
final registrationsProvider = FutureProvider<List<Registration>>((ref) async {
  return ref.watch(registrationRepositoryProvider).fetchRegistrations();
});

/// Branch-transfer repository (Transferred IN / OUT).
final transferRepositoryProvider = Provider<TransferRepository>(
  (ref) => MockTransferRepository(),
);

/// All transfers (both directions) for the Transferred IN/OUT views.
final transfersProvider = FutureProvider<List<StudentTransfer>>((ref) async {
  return ref.watch(transferRepositoryProvider).fetchTransfers();
});

/// Class options `{id, name}` for the form + filters.
///
/// When the roster comes from the school database these must be `sections`
/// rows — that is what [Student.classId] holds — otherwise every class picker
/// would offer ids that match no student.
final classesListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      if (await ref.watch(studentsAreRemoteProvider.future)) {
        final rows = await ref
            .watch(supabaseClientProvider)
            .from('sections')
            .select('id, name')
            .isFilter('deleted_at', null)
            .order('name');
        return [
          for (final r in rows) {'id': r['id'], 'name': r['name']},
        ];
      }
      return [
        for (final c in roster.seedClasses) {'id': c.id, 'name': c.name},
      ];
    });

/// Roster classes that currently contain at least one student.
///
/// Reporting and marks entry must use this rather than the full class
/// catalogue: a school can retain old/empty sections alongside the sections
/// where its current students are enrolled. Offering those empty sections made
/// it appear as though the live student roster was missing.
final populatedClassesListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final classOptions = await ref.watch(classesListProvider.future);
      final nameById = <String, String>{
        for (final option in classOptions)
          option['id'] as String: option['name'] as String,
      };
      final counts = <String, int>{};
      for (final student in await ref.watch(studentsProvider.future)) {
        final classId = student.classId;
        if (classId != null && classId.isNotEmpty) {
          counts[classId] = (counts[classId] ?? 0) + 1;
        }
      }
      return [
        for (final entry in counts.entries)
          {
            'id': entry.key,
            'name': nameById[entry.key] ?? entry.key,
            'studentCount': entry.value,
          },
      ]..sort(
        (a, b) => (a['name'] as String).compareTo(b['name'] as String),
      );
    });

/// Section options — the coarser `classes` grouping when remote (see the
/// mapping note on [SupabaseStudentRepository]), the curriculum groupings
/// offline.
final sectionsListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      if (await ref.watch(studentsAreRemoteProvider.future)) {
        final rows = await ref
            .watch(supabaseClientProvider)
            .from('classes')
            .select('id, name')
            .isFilter('deleted_at', null)
            .order('name');
        return [
          for (final r in rows) {'id': r['id'], 'name': r['name']},
        ];
      }
      return [
        for (final s in seedSections) {'id': s.id, 'name': s.name},
      ];
    });

/// Alias — students_overview_page.dart references it as `sectionsProvider`.
final sectionsProvider = sectionsListProvider;

/// The full class → sections catalogue, for the Students landing grid.
///
/// Deriving the grid from the roster alone hides any class or section that
/// currently holds no students, so this reads the catalogue itself. Empty
/// offline (the seeded groupings in the page are the catalogue there).
typedef ClassSections = ({String name, List<({String id, String name})> sections});

final classSectionsProvider = FutureProvider.autoDispose<List<ClassSections>>((
  ref,
) async {
  if (!await ref.watch(studentsAreRemoteProvider.future)) return const [];
  final rows = await ref
      .watch(supabaseClientProvider)
      .from('classes')
      .select('id, name, sections(id, name, deleted_at)')
      .isFilter('deleted_at', null)
      .order('name');
  return [
    for (final r in rows)
      (
        name: (r['name'] ?? '') as String,
        sections: [
          // The nested rows can't be server-filtered alongside the parent, so
          // soft-deleted sections are dropped here.
          for (final s in (r['sections'] as List? ?? const []))
            if (s['deleted_at'] == null)
              (id: s['id'] as String, name: (s['name'] ?? '') as String),
        ]..sort((a, b) => a.name.compareTo(b.name)),
      ),
  ];
});

/// Students belonging to a single class — powers the Class Roster page.
final classRosterProvider = FutureProvider.autoDispose
    .family<List<Student>, String>((ref, classId) async {
      final students = await ref.watch(studentRepositoryProvider).getStudents();
      return students.where((s) => s.classId == classId).toList();
    });

/// Classes for a given section.
///
/// Against the school database this is a real filter (`sections.class_id`).
/// Offline, [roster.ClassInfo] carries no section reference (only id, name,
/// studentCount, curriculumType), so the full class list is returned as before.
final classesForSectionProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, sectionId) async {
      if (await ref.watch(studentsAreRemoteProvider.future)) {
        final rows = await ref
            .watch(supabaseClientProvider)
            .from('sections')
            .select('id, name')
            .eq('class_id', sectionId)
            .isFilter('deleted_at', null)
            .order('name');
        return [
          for (final r in rows) {'id': r['id'], 'name': r['name']},
        ];
      }
      return [
        for (final c in roster.seedClasses) {'id': c.id, 'name': c.name},
      ];
    });
