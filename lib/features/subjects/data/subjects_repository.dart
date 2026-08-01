import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:edumanage/core/persistence/hive_boxes.dart';
import 'package:edumanage/core/persistence/json_box_store.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'subject_json.dart';
import 'subject_model.dart';

/// Offline subjects catalogue, durably persisted to a Hive box.
///
/// Class/teacher data is no longer owned here — it comes from the real
/// class/teacher providers (see [AddSubjectScreen]) so this repository and
/// the Classes page always agree on what classes exist.
class SubjectsRepository {
  SubjectsRepository();

  static final _store = JsonBoxStore<SubjectModel>(
    HiveBoxes.subjects,
    encode: subjectToJson,
    decode: subjectFromJson,
    idOf: (s) => s.id,
  );

  /// Seeded on first launch, then read back from the box — adding or editing a
  /// subject used to be undone by the next restart.
  static final List<SubjectModel> _subjects = _load();

  static List<SubjectModel> _load() {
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

    String getTeacherIdAndName(String subject, String classId) {
      final seed = (subject + classId).codeUnits.fold<int>(0, (a, b) => a + b);
      final staffId = (seed % 12) + 1; // staff-1 to staff-12
      final teacherNames = [
        'Ahmed Raza', 'Fatima Noor', 'Ayesha Khan', 'Wayez Ahmad',
        'Hafsa Eman', 'Tariq Mahmood', 'Aisha Malik', 'Muhammad Bilal',
        'Zainab Bibi', 'Khurram Shahzad', 'Sadia Yusuf', 'Zeeshan Ali'
      ];
      return 'staff-$staffId|${teacherNames[staffId - 1]}';
    }

    int idSeq = 1000;
    for (final c in roster.seedClasses) {
      final subjects = getSubjectsForClass(c.id);
      for (final subName in subjects) {
        final teacher = getTeacherIdAndName(subName, c.id);
        final teacherParts = teacher.split('|');
        final teacherId = teacherParts.first;
        final teacherName = teacherParts.last;

        list.add(SubjectModel(
          id: 'subj-${idSeq++}',
          name: subName,
          status: 'active',
          classId: c.id,
          className: c.name,
          sectionName: getSectionName(c.id),
          teacherId: teacherId,
          teacherName: teacherName,
          createdAt: DateTime.now(),
        ));
      }
    }

    return list;
  }

  Future<List<SubjectModel>> fetchSubjects({String? searchTerm}) async {

    if (searchTerm == null || searchTerm.trim().isEmpty) {
      return List.unmodifiable(_subjects);
    }
    final term = searchTerm.trim().toLowerCase();
    return _subjects
        .where((s) => s.name.toLowerCase().contains(term))
        .toList();
  }

  Future<SubjectModel> fetchSubjectById(String id) async {

    return _subjects.firstWhere((s) => s.id == id);
  }

  Future<void> updateSubject({
    required String id,
    required String name,
    String? teacherId,
    String? teacherName,
    required String status,
  }) async {

    final index = _subjects.indexWhere((s) => s.id == id);
    if (index != -1) {
      final existing = _subjects[index];
      _subjects[index] = SubjectModel(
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
      persistInBackground(_store.put(_subjects[index]), 'subject $id');
    }
  }

  Future<void> insertSubject({
    required String classId,
    required String className,
    required String sectionName,
    required String name,
    String? teacherId,
    String? teacherName,
    required String status,
  }) async {

    final subject = SubjectModel(
      // Epoch-millis id: already collision-free across restarts (it is derived
      // from the clock, not from a counter that resets), so it needs no
      // sequence recovery.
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
    _subjects.add(subject);
    persistInBackground(_store.put(subject), 'subject ${subject.id}');
  }
}

final subjectsRepositoryProvider = Provider<SubjectsRepository>((ref) => SubjectsRepository());
final subjectsListProvider = FutureProvider<List<SubjectModel>>((ref) {
  return ref.watch(subjectsRepositoryProvider).fetchSubjects();
});