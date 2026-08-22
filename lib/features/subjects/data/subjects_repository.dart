import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/di/providers.dart' show supabaseIsReady;
import '../../../../core/config/app_config.dart';
import '../../../../core/persistence/hive_boxes.dart';
import '../../../../core/persistence/json_box_store.dart' show JsonBoxStore, persistInBackground;
import '../../../features/attendance/data/repositories/mock/mock_attendance_data.dart' as roster;
import 'subject_json.dart';
import 'subject_model.dart';

/// Supabase-backed subjects catalogue. Public API purani mock repository
/// jaisi hi hai (fetchSubjects, fetchSubjectById, updateSubject,
/// insertSubject) — isliye add/edit/list screens ko change nahi karna pada.
class SubjectsRepository {
  // ignore: prefer_initializing_formals
  SubjectsRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;
  SupabaseClient get _supabaseClient => _client ?? Supabase.instance.client;

  bool get _isOffline => !AppConfig.isConfigured || !supabaseIsReady;

  static final _store = JsonBoxStore<SubjectModel>(
    HiveBoxes.subjects,
    encode: subjectToJson,
    decode: subjectFromJson,
    idOf: (s) => s.id,
  );

  static final List<SubjectModel> _offlineSubjects = _loadOffline();

  static List<SubjectModel> _loadOffline() {
    if (_store.isEmpty) {
      final seeded = _seedSubjects();
      _store.putAll(seeded);
      return seeded;
    }
    return _store.readAll();
  }

  static List<SubjectModel> _seedSubjects() {
    final list = <SubjectModel>[];

    List<String> getSubjectsForClass(String classId) {
      if (classId.contains('ece')) {
        return ['English', 'Sindhi', 'Math', 'General Knowledge', 'Art'];
      }
      if (classId.contains('class-1') || classId.contains('class-2')) {
        return ['English', 'Math', 'Sindhi', 'Science', 'S.St', 'Urdu', 'Islamiyat', 'Art'];
      }
      if (classId.contains('class-3') || classId.contains('class-4') || classId.contains('class-5')) {
        return ['English', 'Math', 'Sindhi', 'Science', 'S.St', 'Urdu', 'Islamiyat', 'Art', 'Computer'];
      }
      if (classId.contains('class-6') || classId.contains('class-7') || classId.contains('class-8')) {
        return ['English', 'Math', 'Science', 'S.St', 'Computer', 'Islamiat', 'H.Q', 'Urdu', 'Sindhi'];
      }
      if (classId.contains('class-9')) {
        return ['English', 'Math', 'Biology', 'Computer Science', 'Chemistry', 'Physics', 'Islamiat', 'Sindhi'];
      }
      if (classId.contains('class-10')) {
        return ['English', 'Math', 'Biology', 'Computer Science', 'Chemistry', 'Physics', 'Pakistan Study', 'Urdu'];
      }
      if (classId.contains('class-11')) {
        return ['English', 'Physics', 'Urdu', 'Islamiat', 'Math', 'Biology', 'Chemistry', 'Computer Science'];
      }
      if (classId.contains('class-12')) {
        return ['English', 'Physics', 'P.S', 'Sindhi', 'Math', 'Biology', 'Chemistry', 'Computer Science'];
      }
      return ['English', 'Math', 'Science'];
    }

    String getSectionName(String classId) {
      if (classId.contains('ece')) return 'ECE';
      if (classId.contains('class-1') || classId.contains('class-2') || classId.contains('class-3') || classId.contains('class-4') || classId.contains('class-5')) {
        return 'Junior';
      }
      if (classId.contains('class-6') || classId.contains('class-7') || classId.contains('class-8')) {
        return 'Middle';
      }
      if (classId.contains('class-9') || classId.contains('class-10')) {
        return 'Board';
      }
      return 'Cambridge';
    }

    // Subjects are seeded without a teacher.
    //
    // This used to hash the subject + class into `staff-1..12` and pick a name
    // out of a hardcoded list, so every offline screen showed a teacher who had
    // never been assigned to that subject — and the student dashboard printed
    // that invention next to their real subjects. An unassigned subject renders
    // as "— Not Assigned —", which is the truth until an admin assigns one.
    int idSeq = 1000;
    for (final c in roster.seedClasses) {
      for (final subName in getSubjectsForClass(c.id)) {
        list.add(SubjectModel(
          id: 'subj-${idSeq++}',
          name: subName,
          status: 'active',
          classId: c.id,
          className: c.name,
          sectionName: getSectionName(c.id),
          teacherId: null,
          teacherName: null,
          createdAt: DateTime.now(),
        ));
      }
    }

    return list;
  }

  // App-wide pattern: school_id RLS policies mein already `current_school_id()`
  // Postgres function se resolve hota hai (staff/admin policies dekhein).
  // Isi function ko RPC se call karte hain taake teacher/student module se
  // alag koi naya tareeqa introduce na ho.
  static String? _cachedSchoolId;

  Future<String> _schoolId() async {
    if (_cachedSchoolId != null) return _cachedSchoolId!;
    final result = await _supabaseClient.rpc('current_school_id');
    if (result == null) {
      throw StateError(
        'current_school_id() returned null — user profile has no school_id, or not logged in.',
      );
    }
    _cachedSchoolId = result as String;
    return _cachedSchoolId!;
  }

  // FK names confirmed via information_schema:
  //   subjects_class_id_fkey   (subjects.class_id -> classes.id)
  //   subjects_teacher_id_fkey (subjects.teacher_id -> staff.id)
  //   classes_section_id_fkey  (classes.section_id -> sections.id)
  static const _selectWithJoins =
      '*, classes!subjects_class_id_fkey(name, sections!classes_section_id_fkey(name)), '
      'staff!subjects_teacher_id_fkey(full_name)';

  Future<List<SubjectModel>> fetchSubjects({String? searchTerm}) async {
    if (_isOffline) {
      if (searchTerm == null || searchTerm.trim().isEmpty) {
        return List.unmodifiable(_offlineSubjects);
      }
      final term = searchTerm.trim().toLowerCase();
      return _offlineSubjects
          .where((s) =>
              s.name.toLowerCase().contains(term) ||
              s.className.toLowerCase().contains(term) ||
              (s.teacherName ?? '').toLowerCase().contains(term))
          .toList();
    }

    final rows = await _supabaseClient
        .from('subjects')
        .select(_selectWithJoins)
        .order('name');

    final subjects = (rows as List)
        .cast<Map<String, dynamic>>()
        .map(SubjectModel.fromMap)
        .toList();

    if (searchTerm == null || searchTerm.trim().isEmpty) {
      return subjects;
    }
    final term = searchTerm.trim().toLowerCase();
    return subjects
        .where((s) =>
            s.name.toLowerCase().contains(term) ||
            s.className.toLowerCase().contains(term) ||
            (s.teacherName ?? '').toLowerCase().contains(term))
        .toList();
  }

  Future<SubjectModel> fetchSubjectById(String id) async {
    if (_isOffline) {
      return _offlineSubjects.firstWhere((s) => s.id == id);
    }
    final row = await _supabaseClient
        .from('subjects')
        .select(_selectWithJoins)
        .eq('id', id)
        .single();
    return SubjectModel.fromMap(row);
  }

  Future<void> updateSubject({
    required String id,
    required String name,
    String? teacherId,
    String? teacherName, // unused — teacher name aata hai join se
    required String status,
  }) async {
    if (_isOffline) {
      final index = _offlineSubjects.indexWhere((s) => s.id == id);
      if (index != -1) {
        final existing = _offlineSubjects[index];
        _offlineSubjects[index] = SubjectModel(
          id: existing.id,
          name: name,
          status: status,
          classId: existing.classId,
          className: existing.className,
          sectionName: existing.sectionName,
          teacherId: teacherId,
          teacherName: teacherName,
          createdAt: existing.createdAt,
        );
        persistInBackground(_store.put(_offlineSubjects[index]), 'subject $id');
      }
      return;
    }
    await _supabaseClient.from('subjects').update({
      'name': name,
      'teacher_id': teacherId,
      'deleted_at':
          status == 'inactive' ? DateTime.now().toIso8601String() : null,
    }).eq('id', id);
  }

  Future<void> insertSubject({
    required String classId,
    required String className, // unused — join se aata hai
    required String sectionName, // unused — join se aata hai
    required String name,
    String? teacherId,
    String? teacherName, // unused
    required String status,
    String? curriculumType,
  }) async {
    if (_isOffline) {
      final subject = SubjectModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        status: status,
        classId: classId,
        className: className,
        sectionName: sectionName,
        teacherId: teacherId,
        teacherName: teacherName,
        createdAt: DateTime.now(),
      );
      _offlineSubjects.add(subject);
      persistInBackground(_store.put(subject), 'subject ${subject.id}');
      return;
    }
    final schoolId = await _schoolId();
    await _supabaseClient.from('subjects').insert({
      'school_id': schoolId,
      'class_id': classId,
      'name': name,
      'teacher_id': teacherId,
      'curriculum_type': curriculumType,
      'deleted_at':
          status == 'inactive' ? DateTime.now().toIso8601String() : null,
    });
  }
}

final subjectsRepositoryProvider =
    Provider<SubjectsRepository>((ref) => SubjectsRepository());
/// Subjects have no offline store, so with no Supabase client there is nothing
/// to read — an empty catalogue, not an error. Screens that consume this (the
/// student dashboard) then render around it instead of replacing themselves
/// with a failure state. A query that fails while Supabase *is* up still
/// surfaces its error, and the admin Subjects screens hold their own
/// repository so they keep reporting real failures either way.
final subjectsListProvider = FutureProvider<List<SubjectModel>>((ref) async {
  if (!AppConfig.isConfigured || !supabaseIsReady) return const [];
  return ref.watch(subjectsRepositoryProvider).fetchSubjects();
});

/// The subjects taught to one class. The student dashboard reads this rather
/// than [subjectsListProvider], which is the whole school's catalogue — a
/// student was being shown every subject the school teaches, including the ones
/// their class does not take.
final subjectsForClassProvider = FutureProvider.family
    .autoDispose<List<SubjectModel>, String>((ref, classId) async {
  if (classId.isEmpty) return const [];
  final all = await ref.watch(subjectsListProvider.future);
  return [
    for (final s in all)
      if (s.classId == classId && s.status == 'active') s,
  ];
});
