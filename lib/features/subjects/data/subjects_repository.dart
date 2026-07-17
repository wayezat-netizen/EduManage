import 'subject_model.dart';

/// Temporary offline mock — keeps subjects in memory instead of hitting Supabase.
/// Data resets every time the app restarts.
class SubjectsRepository {
  SubjectsRepository();

  static final List<SubjectModel> _subjects = [
    SubjectModel(
      id: '1',
      name: 'Mathematics',
      status: 'active',
      classId: 'class-1',
      className: 'Class 1-A',
      sectionName: 'Section A',
      teacherId: 'teacher-1',
      teacherName: 'Demo Teacher One',
      createdAt: DateTime.now(),
    ),
  ];

  static final List<Map<String, dynamic>> _teachers = [
    {'id': 'teacher-1', 'full_name': 'Demo Teacher One'},
    {'id': 'teacher-2', 'full_name': 'Demo Teacher Two'},
  ];

  static final List<Map<String, dynamic>> _classes = [
    {
      'id': 'class-1',
      'name': 'Class 1-A',
      'sections': {'name': 'Section A'},
    },
  ];

  Future<List<SubjectModel>> fetchSubjects({String? searchTerm}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (searchTerm == null || searchTerm.trim().isEmpty) {
      return List.unmodifiable(_subjects);
    }
    final term = searchTerm.trim().toLowerCase();
    return _subjects.where((s) => s.name.toLowerCase().contains(term)).toList();
  }

  Future<SubjectModel> fetchSubjectById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _subjects.firstWhere((s) => s.id == id);
  }

  Future<void> updateSubject({
    required String id,
    required String name,
    String? teacherId,
    required String status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _subjects.indexWhere((s) => s.id == id);
    if (index != -1) {
      final existing = _subjects[index];
      final teacherName =
          _teachers.firstWhere(
                (t) => t['id'] == teacherId,
                orElse: () => const {'full_name': null},
              )['full_name']
              as String?;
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

  Future<List<Map<String, dynamic>>> fetchTeachers() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List.unmodifiable(_teachers);
  }

  Future<List<Map<String, dynamic>>> fetchClasses() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List.unmodifiable(_classes);
  }

  Future<void> insertSubject({
    required String classId,
    required String name,
    String? teacherId,
    required String status,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final classInfo = _classes.firstWhere((c) => c['id'] == classId);
    final section = classInfo['sections'] as Map<String, dynamic>?;
    final teacherName =
        _teachers.firstWhere(
              (t) => t['id'] == teacherId,
              orElse: () => const {'full_name': null},
            )['full_name']
            as String?;

    _subjects.add(
      SubjectModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        status: status,
        classId: classId,
        className: classInfo['name'] as String,
        sectionName: (section?['name'] as String?) ?? '—',
        teacherId: teacherId,
        teacherName: teacherName,
        createdAt: DateTime.now(),
      ),
    );
  }
}
