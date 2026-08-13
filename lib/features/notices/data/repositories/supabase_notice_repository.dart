import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/notice.dart';
import '../../domain/repositories/notice_repository.dart';

class SupabaseNoticeRepository implements NoticeRepository {
  SupabaseNoticeRepository(this._client);
  final SupabaseClient _client;

  Future<String> _getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No authenticated user found.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('User profile not found.');
    return rows.first['school_id'] as String;
  }

  Notice _mapNotice(Map<String, dynamic> r) {
    return Notice(
      id: r['id'] as String,
      schoolId: r['school_id'] as String,
      title: r['title'] as String,
      body: r['body'] as String,
      publishedAt: DateTime.parse(r['published_at'] as String),
      pinned: r['pinned'] as bool? ?? false,
      audience: r['audience'] as String? ?? 'all',
      saved: r['saved'] as bool? ?? false,
      scheduledFor: r['scheduled_for'] != null ? DateTime.parse(r['scheduled_for'] as String) : null,
      targetClass: r['target_class'] as String?,
      noticeType: r['notice_type'] as String? ?? 'notice',
      category: r['category'] as String?,
      priority: r['priority'] as String? ?? 'normal',
      expiresAt: r['expires_at'] != null ? DateTime.parse(r['expires_at'] as String) : null,
      attachmentName: r['attachment_name'] as String?,
      createdBy: r['created_by'] as String?,
      createdByRole: r['created_by_role'] as String? ?? 'admin',
      targetSection: r['target_section'] as String?,
      targetStudentId: r['target_student_id'] as String?,
      targetTeacherId: r['target_teacher_id'] as String?,
      subject: r['subject'] as String?,
      dueDate: r['due_date'] != null ? DateTime.parse(r['due_date'] as String) : null,
      readBy: (r['read_by'] as List? ?? const []).cast<String>(),
    );
  }

  @override
  Future<Either<Failure, List<Notice>>> fetchNotices() => guard(() async {
    final rows = await _client
        .from('notices')
        .select()
        .isFilter('deleted_at', null)
        .order('pinned', ascending: false)
        .order('published_at', ascending: false);
    return rows.map(_mapNotice).toList();
  });

  @override
  Future<Either<Failure, Notice>> addNotice({
    required String title,
    required String body,
    required String audience,
    DateTime? scheduledFor,
    String? targetClass,
    String noticeType = 'notice',
    String? category,
    String priority = 'normal',
    DateTime? expiresAt,
    String? attachmentName,
    String? createdBy,
    String createdByRole = 'admin',
    String? targetSection,
    String? targetStudentId,
    String? targetTeacherId,
    String? subject,
    DateTime? dueDate,
  }) => guard(() async {
    final schoolId = await _getSchoolId();
    final row = await _client.from('notices').insert({
      'school_id': schoolId,
      'title': title,
      'body': body,
      'audience': audience,
      'scheduled_for': scheduledFor?.toIso8601String(),
      'target_class': targetClass,
      'notice_type': noticeType,
      'category': category,
      'priority': priority,
      'expires_at': expiresAt?.toIso8601String(),
      'attachment_name': attachmentName,
      'created_by': createdBy,
      'created_by_role': createdByRole,
      'target_section': targetSection,
      'target_student_id': targetStudentId,
      'target_teacher_id': targetTeacherId,
      'subject': subject,
      'due_date': dueDate?.toIso8601String(),
      'published_at': DateTime.now().toIso8601String(),
      'read_by': <String>[],
    }).select().single();
    return _mapNotice(row);
  });

  @override
  Future<Either<Failure, Unit>> toggleSaved(String noticeId) => guard(() async {
    final row = await _client
        .from('notices')
        .select('saved')
        .eq('id', noticeId)
        .single();
    final currentSaved = row['saved'] as bool? ?? false;
    await _client
        .from('notices')
        .update({'saved': !currentSaved})
        .eq('id', noticeId);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> markRead({
    required String noticeId,
    required String userId,
  }) => guard(() async {
    final row = await _client
        .from('notices')
        .select('read_by')
        .eq('id', noticeId)
        .single();
    final readBy = (row['read_by'] as List? ?? const []).cast<String>().toList();
    if (!readBy.contains(userId)) {
      readBy.add(userId);
      await _client
          .from('notices')
          .update({'read_by': readBy})
          .eq('id', noticeId);
    }
    return unit;
  });
}
