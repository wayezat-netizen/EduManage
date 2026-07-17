class SubjectModel {
  const SubjectModel({
    required this.id,
    required this.name,
    required this.status,
    required this.classId,
    required this.className,
    required this.sectionName,
    required this.teacherId,
    required this.teacherName,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String status;
  final String? classId;
  final String className;
  final String sectionName;
  final String? teacherId;
  final String? teacherName;
  final DateTime createdAt;

  factory SubjectModel.fromMap(Map<String, dynamic> map) {
    final klass = map['classes'] as Map<String, dynamic>?;
    final section = klass?['sections'] as Map<String, dynamic>?;
    final teacher = map['staff'] as Map<String, dynamic>?;

    return SubjectModel(
      id: map['id'] as String,
      name: (map['name'] ?? '') as String,
      status: (map['status'] ?? 'active') as String,
      classId: map['class_id'] as String?,
      className: (klass?['name'] ?? '— not assigned —') as String,
      sectionName: (section?['name'] ?? '—') as String,
      teacherId: map['teacher_id'] as String?,
      teacherName: teacher?['full_name'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
