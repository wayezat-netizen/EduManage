class SchoolClass {
  const SchoolClass({
    required this.id, required this.sectionId, required this.name, this.studentCount = 0,
    this.sectionName, this.classType, this.teacherId, this.teacherName, this.totalWeekDays,
    this.capacity, this.description, this.department, this.status = 'active',
    required this.createdAt, required this.updatedAt,
  });
  final String id, sectionId, name;
  final int studentCount;
  final String? sectionName, classType, teacherId, teacherName, description, department;
  final int? totalWeekDays, capacity;
  final String status;
  final DateTime createdAt, updatedAt;
  bool get isLocked => status == 'locked';

  /// True when this row has no section assigned yet — surfaced in the UI
  /// instead of crashing, so a data-entry gap doesn't take the whole list down.
  bool get hasNoSection => sectionId.isEmpty;

  SchoolClass copyWith({String? name, String? sectionId, int? studentCount, String? sectionName,
      String? classType, String? teacherId, String? teacherName, int? totalWeekDays, int? capacity,
      String? description, String? department, String? status, DateTime? createdAt, DateTime? updatedAt}) => SchoolClass(
    id: id, name: name ?? this.name, sectionId: sectionId ?? this.sectionId,
    studentCount: studentCount ?? this.studentCount, sectionName: sectionName ?? this.sectionName,
    classType: classType ?? this.classType, teacherId: teacherId ?? this.teacherId,
    teacherName: teacherName ?? this.teacherName, totalWeekDays: totalWeekDays ?? this.totalWeekDays,
    capacity: capacity ?? this.capacity, description: description ?? this.description,
    department: department ?? this.department, status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt, updatedAt: updatedAt ?? this.updatedAt,
  );

  /// Reads a Supabase `classes` row. Every field that isn't guaranteed
  /// NOT NULL by the schema is read defensively — a gap in one row's data
  /// (e.g. a class saved before `section_id` was required) shows up as
  /// "Unassigned" in the UI rather than crashing the whole Classes list.
  factory SchoolClass.fromJson(Map<String, dynamic> json) => SchoolClass(
    id: json['id'] as String,
    sectionId: json['section_id'] as String? ?? '',
    name: json['name'] as String? ?? 'Untitled class',
    studentCount: (json['student_count'] as num?)?.toInt() ?? 0,
    sectionName: (json['sections'] as Map<String, dynamic>?)?['name'] as String?,
    classType: json['class_type'] as String?, teacherId: json['teacher_id'] as String?,
    teacherName: (json['staff'] as Map<String, dynamic>?)?['full_name'] as String?,
    totalWeekDays: (json['total_week_days'] as num?)?.toInt(), capacity: (json['capacity'] as num?)?.toInt(),
    description: json['description'] as String?, department: json['department'] as String?,
    status: json['status'] as String? ?? 'active',
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
  updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ?? DateTime.now(),
  );
}