/// Hand-written JSON mappers for the Homework entities.
///
/// NOTE on [HomeworkItem.attachmentBytes]: the raw bytes are deliberately NOT
/// persisted. Nothing in the app reads them back (the UI shows
/// `attachmentName` only), and [JsonBoxStore.readAll] decodes the whole box
/// during bootstrap — parking unbounded file blobs there would put every
/// attachment ever uploaded on the app's startup path. The name round-trips, so
/// the restored homework looks and behaves exactly as it did before restart.
library;

import '../../domain/entities/homework_item.dart';
import '../../domain/entities/homework_submission.dart';

Map<String, dynamic> homeworkItemToJson(HomeworkItem h) => {
  'id': h.id,
  'teacherId': h.teacherId,
  'classId': h.classId,
  'className': h.className,
  'subjectName': h.subjectName,
  'title': h.title,
  'description': h.description,
  'dueDate': h.dueDate.toIso8601String(),
  'assignedAt': h.assignedAt.toIso8601String(),
  if (h.attachmentName != null) 'attachmentName': h.attachmentName,
};

HomeworkItem homeworkItemFromJson(Map<String, dynamic> json) => HomeworkItem(
  id: json['id'] as String,
  teacherId: json['teacherId'] as String,
  classId: json['classId'] as String,
  className: json['className'] as String,
  subjectName: json['subjectName'] as String,
  title: json['title'] as String,
  description: json['description'] as String,
  dueDate: DateTime.parse(json['dueDate'] as String),
  assignedAt: DateTime.parse(json['assignedAt'] as String),
  attachmentName: json['attachmentName'] as String?,
);

Map<String, dynamic> homeworkSubmissionToJson(HomeworkSubmission s) => {
  'id': s.id,
  'homeworkId': s.homeworkId,
  'studentId': s.studentId,
  'studentName': s.studentName,
  'fileName': s.fileName,
  'submittedAt': s.submittedAt.toIso8601String(),
  'dueDate': s.dueDate.toIso8601String(),
};

HomeworkSubmission homeworkSubmissionFromJson(Map<String, dynamic> json) =>
    HomeworkSubmission(
      id: json['id'] as String,
      homeworkId: json['homeworkId'] as String,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      fileName: json['fileName'] as String,
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      dueDate: DateTime.parse(json['dueDate'] as String),
    );
