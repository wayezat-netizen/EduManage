import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'subject_model.dart';

/// Temporary offline mock — keeps subjects in memory instead of hitting Supabase.
/// Data resets every time the app restarts.
///
/// Class/teacher data is no longer owned here — it comes from the real
/// class/teacher providers (see [AddSubjectScreen]) so this repository and
/// the Classes page always agree on what classes exist.
class SubjectsRepository {
  SubjectsRepository();

  static final List<SubjectModel> _subjects = _seedSubjects();

  static List<SubjectModel> _seedSubjects() {
    final list = <SubjectModel>[];
    final sections = ['A', 'B', 'C', 'D'];

    final classSubjects = {
      1: ['English', 'Urdu', 'Mathematics', 'General Science', 'Islamiat', 'Computer', 'General Knowledge', 'Art'],
      2: ['English', 'Urdu', 'Mathematics', 'General Science', 'Islamiat', 'Computer', 'General Knowledge', 'Art'],
      3: ['English', 'Urdu', 'Mathematics', 'Science', 'Islamiat', 'Computer', 'Social Studies', 'Art'],
      4: ['English', 'Urdu', 'Mathematics', 'Science', 'Islamiat', 'Computer', 'Social Studies'],
      5: ['English', 'Urdu', 'Mathematics', 'Science', 'Islamiat', 'Computer', 'Social Studies'],
      6: ['English', 'Urdu', 'Mathematics', 'General Science', 'Islamiat', 'Computer Science', 'History', 'Geography'],
      7: ['English', 'Urdu', 'Mathematics', 'General Science', 'Islamiat', 'Computer Science', 'History', 'Geography'],
      8: ['English', 'Urdu', 'Mathematics', 'General Science', 'Islamiat', 'Computer Science', 'Pakistan Studies'],
      9: ['English', 'Urdu', 'Mathematics', 'Physics', 'Chemistry', 'Biology', 'Computer Science', 'Islamiat', 'Pakistan Studies'],
      10: ['English', 'Urdu', 'Mathematics', 'Physics', 'Chemistry', 'Biology', 'Computer Science', 'Islamiat', 'Pakistan Studies'],
    };

    String? getTeacherIdAndName(String subject, int classNum, String section) {
      if (subject == 'English') {
        if (classNum <= 3) return 'staff-2|Fatima Noor';
        if (classNum <= 7) return 'staff-9|Aisha Malik';
        return 'staff-13|Sadia Yusuf';
      }
      if (subject == 'Urdu') {
        if (classNum <= 5) return 'staff-7|Hafsa Eman';
        return 'staff-10|Muhammad Bilal';
      }
      if (subject == 'Mathematics') {
        if (classNum <= 5) return 'staff-5|Ayesha Khan';
        return 'staff-8|Tariq Mahmood';
      }
      if (subject == 'General Science' || subject == 'Science') {
        if (classNum <= 3) return 'staff-6|Wayez Ahmad';
        if (classNum <= 6) return 'staff-11|Zainab Bibi';
        return 'staff-1|Ahmed Raza';
      }
      if (subject == 'Physics') {
        if (classNum == 9) return 'staff-1|Ahmed Raza';
        return 'staff-8|Tariq Mahmood';
      }
      if (subject == 'Chemistry') {
        if (classNum == 10) return 'staff-1|Ahmed Raza';
        return 'staff-6|Wayez Ahmad';
      }
      if (subject == 'Biology') {
        return 'staff-6|Wayez Ahmad';
      }
      if (subject == 'Islamiat') {
        if (classNum <= 5) return 'staff-7|Hafsa Eman';
        return 'staff-10|Muhammad Bilal';
      }
      if (subject == 'Computer' || subject == 'Computer Science') {
        if (classNum <= 5) return 'staff-5|Ayesha Khan';
        if (classNum <= 8) return 'staff-12|Khurram Shahzad';
        return 'staff-8|Tariq Mahmood';
      }
      if (subject == 'General Knowledge') {
        if (classNum == 1) return 'staff-2|Fatima Noor';
        return 'staff-11|Zainab Bibi';
      }
      if (subject == 'Art') {
        if (classNum == 1) return 'staff-2|Fatima Noor';
        if (classNum == 2) return 'staff-13|Sadia Yusuf';
        if (classNum == 3) return 'staff-5|Ayesha Khan';
        return 'staff-11|Zainab Bibi';
      }
      if (subject == 'Social Studies') {
        return 'staff-9|Aisha Malik';
      }
      if (subject == 'History') {
        if (classNum == 6) return 'staff-7|Hafsa Eman';
        return 'staff-12|Khurram Shahzad';
      }
      if (subject == 'Geography') {
        if (classNum == 6) return 'staff-12|Khurram Shahzad';
        return 'staff-9|Aisha Malik';
      }
      if (subject == 'Pakistan Studies') {
        return 'staff-10|Muhammad Bilal';
      }
      return null;
    }

    int idSeq = 1000;
    for (int classNum = 1; classNum <= 10; classNum++) {
      final subjects = classSubjects[classNum]!;
      for (final sec in sections) {
        final classId = 'class-$classNum${sec.toLowerCase()}';
        final className = 'Class $classNum - $sec';
        for (final subName in subjects) {
          final teacher = getTeacherIdAndName(subName, classNum, sec);
          final teacherParts = teacher?.split('|');
          final teacherId = teacherParts?.first;
          final teacherName = teacherParts?.last;

          list.add(SubjectModel(
            id: 'subj-${idSeq++}',
            name: subName,
            status: 'active',
            classId: classId,
            className: className,
            sectionName: classNum <= 5 ? 'Junior' : (classNum <= 8 ? 'Middle' : 'Board'),
            teacherId: teacherId,
            teacherName: teacherName,
            createdAt: DateTime.now(),
          ));
        }
      }
    }

    return list;
  }

  Future<List<SubjectModel>> fetchSubjects({String? searchTerm}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (searchTerm == null || searchTerm.trim().isEmpty) {
      return List.unmodifiable(_subjects);
    }
    final term = searchTerm.trim().toLowerCase();
    return _subjects
        .where((s) => s.name.toLowerCase().contains(term))
        .toList();
  }

  Future<SubjectModel> fetchSubjectById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _subjects.firstWhere((s) => s.id == id);
  }

  Future<void> updateSubject({
    required String id,
    required String name,
    String? teacherId,
    String? teacherName,
    required String status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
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
    await Future.delayed(const Duration(milliseconds: 300));
    _subjects.add(
      SubjectModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        status: status,
        classId: classId,
        className: className,
        sectionName: sectionName,
        teacherId: teacherId,
        teacherName: teacherName,
        createdAt: DateTime.now(),
      ),
    );
  }
}

final subjectsRepositoryProvider = Provider<SubjectsRepository>((ref) => SubjectsRepository());
final subjectsListProvider = FutureProvider<List<SubjectModel>>((ref) {
  return ref.watch(subjectsRepositoryProvider).fetchSubjects();
});