import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'subject_model.dart';

/// Supabase-backed subjects catalogue. Public API purani mock repository
/// jaisi hi hai (fetchSubjects, fetchSubjectById, updateSubject,
/// insertSubject) — isliye add/edit/list screens ko change nahi karna pada.
class SubjectsRepository {
  SubjectsRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // App-wide pattern: school_id RLS policies mein already `current_school_id()`
  // Postgres function se resolve hota hai (staff/admin policies dekhein).
  // Isi function ko RPC se call karte hain taake teacher/student module se
  // alag koi naya tareeqa introduce na ho.
  static String? _cachedSchoolId;

  Future<String> _schoolId() async {
    if (_cachedSchoolId != null) return _cachedSchoolId!;
    final result = await _client.rpc('current_school_id');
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
    final rows = await _client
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
    final row = await _client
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
    await _client.from('subjects').update({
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
    final schoolId = await _schoolId();
    await _client.from('subjects').insert({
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
final subjectsListProvider = FutureProvider<List<SubjectModel>>((ref) {
  return ref.watch(subjectsRepositoryProvider).fetchSubjects();
});