/// Hand-written JSON mappers for [Notice].
///
/// Same DTO-mapper convention as `finance_json.dart` / `student_json.dart` —
/// no codegen, persisted shape reviewable in one place.
library;

import '../../domain/entities/notice.dart';

String? _iso(DateTime? d) => d?.toIso8601String();
DateTime? _date(Object? v) =>
    v == null ? null : DateTime.tryParse(v as String);

Map<String, dynamic> noticeToJson(Notice n) => {
  'id': n.id,
  'schoolId': n.schoolId,
  'title': n.title,
  'body': n.body,
  'publishedAt': n.publishedAt.toIso8601String(),
  'pinned': n.pinned,
  'audience': n.audience,
  'saved': n.saved,
  'noticeType': n.noticeType,
  'priority': n.priority,
  'createdByRole': n.createdByRole,
  'readBy': n.readBy,
  if (n.scheduledFor != null) 'scheduledFor': _iso(n.scheduledFor),
  if (n.targetClass != null) 'targetClass': n.targetClass,
  if (n.category != null) 'category': n.category,
  if (n.expiresAt != null) 'expiresAt': _iso(n.expiresAt),
  if (n.attachmentName != null) 'attachmentName': n.attachmentName,
  if (n.createdBy != null) 'createdBy': n.createdBy,
  if (n.targetSection != null) 'targetSection': n.targetSection,
  if (n.targetStudentId != null) 'targetStudentId': n.targetStudentId,
  if (n.targetTeacherId != null) 'targetTeacherId': n.targetTeacherId,
  if (n.subject != null) 'subject': n.subject,
  if (n.dueDate != null) 'dueDate': _iso(n.dueDate),
};

Notice noticeFromJson(Map<String, dynamic> json) => Notice(
  id: json['id'] as String,
  schoolId: json['schoolId'] as String,
  title: json['title'] as String,
  body: json['body'] as String,
  publishedAt: DateTime.parse(json['publishedAt'] as String),
  pinned: json['pinned'] as bool? ?? false,
  audience: json['audience'] as String? ?? 'all',
  saved: json['saved'] as bool? ?? false,
  scheduledFor: _date(json['scheduledFor']),
  targetClass: json['targetClass'] as String?,
  noticeType: json['noticeType'] as String? ?? 'notice',
  category: json['category'] as String?,
  priority: json['priority'] as String? ?? 'normal',
  expiresAt: _date(json['expiresAt']),
  attachmentName: json['attachmentName'] as String?,
  createdBy: json['createdBy'] as String?,
  createdByRole: json['createdByRole'] as String? ?? 'admin',
  targetSection: json['targetSection'] as String?,
  targetStudentId: json['targetStudentId'] as String?,
  targetTeacherId: json['targetTeacherId'] as String?,
  subject: json['subject'] as String?,
  dueDate: _date(json['dueDate']),
  readBy: [
    for (final id in (json['readBy'] as List? ?? const [])) id as String,
  ],
);
