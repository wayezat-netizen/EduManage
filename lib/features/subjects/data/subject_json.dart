/// Hand-written JSON mappers for [SubjectModel] persistence.
///
/// Distinct from [SubjectModel.fromMap], which decodes the *Supabase* row shape
/// (nested `classes` / `sections` / `staff` joins). This pair round-trips the
/// flat local entity through the Hive box.
library;

import 'subject_model.dart';

Map<String, dynamic> subjectToJson(SubjectModel s) => {
  'id': s.id,
  'name': s.name,
  'status': s.status,
  'className': s.className,
  'sectionName': s.sectionName,
  'createdAt': s.createdAt.toIso8601String(),
  if (s.classId != null) 'classId': s.classId,
  if (s.teacherId != null) 'teacherId': s.teacherId,
  if (s.teacherName != null) 'teacherName': s.teacherName,
};

SubjectModel subjectFromJson(Map<String, dynamic> json) => SubjectModel(
  id: json['id'] as String,
  name: json['name'] as String,
  status: json['status'] as String? ?? 'active',
  classId: json['classId'] as String?,
  className: json['className'] as String? ?? '— not assigned —',
  sectionName: json['sectionName'] as String? ?? '—',
  teacherId: json['teacherId'] as String?,
  teacherName: json['teacherName'] as String?,
  createdAt:
      DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
);
