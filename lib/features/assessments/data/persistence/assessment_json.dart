library;

import '../../domain/entities/assessment_item.dart';

Map<String, dynamic> assessmentItemToJson(AssessmentItem item) => {
  'id': item.id,
  'teacherId': item.teacherId,
  'classId': item.classId,
  'className': item.className,
  'subjectName': item.subjectName,
  'termId': item.termId,
  'termName': item.termName,
  'kind': item.kind.value,
  'title': item.title,
  if (item.description != null) 'description': item.description,
  'maxMarks': item.maxMarks,
  if (item.dueDate != null) 'dueDate': item.dueDate!.toIso8601String(),
  'createdAt': item.createdAt.toIso8601String(),
};

AssessmentItem assessmentItemFromJson(Map<String, dynamic> json) =>
    AssessmentItem(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      classId: json['classId'] as String,
      className: json['className'] as String,
      subjectName: json['subjectName'] as String,
      termId: json['termId'] as String,
      termName: json['termName'] as String,
      kind: AssessmentKind.fromValue(json['kind'] as String),
      title: json['title'] as String,
      description: json['description'] as String?,
      maxMarks: (json['maxMarks'] as num).toDouble(),
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
