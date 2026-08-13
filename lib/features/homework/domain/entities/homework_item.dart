import 'dart:typed_data';

class HomeworkItem {
  const HomeworkItem({
    required this.id,
    required this.teacherId,
    required this.classId,
    required this.className,
    required this.subjectName,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.assignedAt,
    this.attachmentName,
    this.attachmentPath,
    this.attachmentBytes,
  });

  final String id;
  final String teacherId;
  final String classId;
  final String className;
  final String subjectName;
  final String title;
  final String description;
  final DateTime dueDate;
  final DateTime assignedAt;
  final String? attachmentName;
  final String? attachmentPath;
  final Uint8List? attachmentBytes;
}
