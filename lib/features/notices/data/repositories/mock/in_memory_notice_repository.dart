/// Phase-1 in-memory [NoticeRepository] — canned notices, no backend. Now
/// mutable so Add Notice / Saved Notice / Mark Read work in the demo. Swapped
/// for a Supabase-backed impl (with realtime) in Phase 2 — the seed below maps
/// 1:1 to the future `notices` table columns.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/notice.dart';
import '../../../domain/repositories/notice_repository.dart';
import '../../persistence/notice_json.dart';

class InMemoryNoticeRepository implements NoticeRepository {
  InMemoryNoticeRepository() {
    // Notices, and the saved/read flags on them, are now durable — posting a
    // notice or bookmarking one used to survive only until the next launch.
    if (_store.isEmpty) {
      _notices = _seed();
      _store.putAll(_notices);
    } else {
      _notices = _store.readAll();
    }
    _seq = highestSequence(_notices.map((n) => n.id), 'ntc-', floor: 100);
  }

  final _store = JsonBoxStore<Notice>(
    HiveBoxes.notices,
    encode: noticeToJson,
    decode: noticeFromJson,
    idOf: (n) => n.id,
  );

  late final List<Notice> _notices;
  late int _seq;

  static List<Notice> _seed() {
    final now = DateTime.now();
    DateTime ago(int days) => now.subtract(Duration(days: days));
    DateTime inDays(int days) => now.add(Duration(days: days));
    return [
      // ── Original school-wide notices (unchanged ids / behaviour) ───────────
      Notice(
        id: 'ntc-01',
        schoolId: 'demo-school',
        title: 'Parent-Teacher Meeting',
        body: 'PTM for all classes is scheduled for this Saturday, 9:00 AM.',
        publishedAt: ago(1),
        pinned: true,
        saved: true,
        category: 'Event',
        priority: 'high',
        createdBy: 'Admin Office',
        expiresAt: inDays(6),
      ),
      Notice(
        id: 'ntc-02',
        schoolId: 'demo-school',
        title: 'Mid-Term Exams Schedule',
        body:
            'Mid-term examinations begin next Monday. Datesheet on the board.',
        publishedAt: ago(3),
        audience: 'students',
        noticeType: 'exam',
        category: 'Exam',
        priority: 'urgent',
        createdBy: 'Academic Department',
        dueDate: inDays(4),
        expiresAt: inDays(10),
      ),
      Notice(
        id: 'ntc-03',
        schoolId: 'demo-school',
        title: 'Fee Submission Reminder',
        body:
            'July fee challans are due by the 10th. Kindly clear dues on time.',
        publishedAt: ago(5),
        category: 'Fee',
        priority: 'high',
        createdBy: 'Finance Office',
      ),
      Notice(
        id: 'ntc-04',
        schoolId: 'demo-school',
        title: 'Independence Day Holiday',
        body: 'The school will remain closed on 14th August.',
        publishedAt: ago(8),
        category: 'General',
        createdBy: 'Admin Office',
      ),

      // ── Teachers-only ──────────────────────────────────────────────────────
      Notice(
        id: 'ntc-05',
        schoolId: 'demo-school',
        title: 'Staff Meeting — Result Compilation',
        body:
            'All teachers to submit term marks by Thursday. Meeting at 2:00 PM '
            'in the staff room.',
        publishedAt: ago(2),
        audience: 'teachers',
        category: 'General',
        priority: 'high',
        createdBy: 'Principal',
        attachmentName: 'marks_template.xlsx',
      ),

      // ── Teacher-authored, class/section targeted (students only) ───────────
      Notice(
        id: 'ntc-06',
        schoolId: 'demo-school',
        title: 'English — Essay Homework',
        body:
            'Write a 300-word essay on "My Favourite Book". Submit in your '
            'notebook.',
        publishedAt: ago(1),
        audience: 'students',
        noticeType: 'homework',
        category: 'Homework',
        priority: 'normal',
        subject: 'English',
        targetClass: 'Grade 6',
        targetSection: 'A',
        dueDate: now, // due today
        createdBy: 'Wayez Amir',
        createdByRole: 'teacher',
      ),
      Notice(
        id: 'ntc-07',
        schoolId: 'demo-school',
        title: 'Mathematics — Chapter 4 Assignment',
        body: 'Complete exercises 4.1 to 4.3. Show all working.',
        publishedAt: ago(2),
        audience: 'students',
        noticeType: 'assignment',
        category: 'Assignment',
        priority: 'normal',
        subject: 'Mathematics',
        targetClass: 'Grade 6',
        targetSection: 'A',
        dueDate: inDays(3),
        attachmentName: 'ch4_worksheet.pdf',
        createdBy: 'Sana Riaz',
        createdByRole: 'teacher',
      ),
      Notice(
        id: 'ntc-08',
        schoolId: 'demo-school',
        title: 'Science — Surprise Test',
        body: 'A short test on Chapter 2 (The Water Cycle) will be held Friday.',
        publishedAt: ago(4),
        audience: 'students',
        noticeType: 'test',
        category: 'Exam',
        priority: 'high',
        subject: 'Science',
        targetClass: 'Grade 6',
        targetSection: 'A',
        dueDate: inDays(2),
        createdBy: 'Sana Riaz',
        createdByRole: 'teacher',
      ),

      // ── Expired (for the student "Expired" section) ────────────────────────
      Notice(
        id: 'ntc-09',
        schoolId: 'demo-school',
        title: 'Annual Sports Day Trials',
        body: 'Trials were held last week. Selected students have been informed.',
        publishedAt: ago(20),
        audience: 'students',
        category: 'Sports',
        createdBy: 'Sports Department',
        expiresAt: ago(5),
      ),
    ];
  }

  @override
  Future<Either<Failure, List<Notice>>> fetchNotices() async {
    final list = [..._notices]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.publishedAt.compareTo(a.publishedAt);
      });
    return Right(list);
  }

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
  }) async {
    final notice = Notice(
      id: 'ntc-${++_seq}',
      schoolId: 'demo-school',
      title: title,
      body: body,
      audience: audience,
      publishedAt: DateTime.now(),
      scheduledFor: scheduledFor,
      targetClass: targetClass,
      noticeType: noticeType,
      category: category,
      priority: priority,
      expiresAt: expiresAt,
      attachmentName: attachmentName,
      createdBy: createdBy,
      createdByRole: createdByRole,
      targetSection: targetSection,
      targetStudentId: targetStudentId,
      targetTeacherId: targetTeacherId,
      subject: subject,
      dueDate: dueDate,
    );
    _notices.add(notice);
    persistInBackground(_store.put(notice), 'notice ${notice.id}');
    return Right(notice);
  }

  @override
  Future<Either<Failure, Unit>> toggleSaved(String noticeId) async {
    final i = _notices.indexWhere((n) => n.id == noticeId);
    if (i == -1) return const Left(ServerFailure('Notice not found.'));
    _notices[i] = _notices[i].copyWith(saved: !_notices[i].saved);
    persistInBackground(_store.put(_notices[i]), 'notice $noticeId');
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> markRead({
    required String noticeId,
    required String userId,
  }) async {
    final i = _notices.indexWhere((n) => n.id == noticeId);
    if (i == -1) return const Left(ServerFailure('Notice not found.'));
    final current = _notices[i];
    if (!current.readBy.contains(userId)) {
      _notices[i] = current.copyWith(readBy: [...current.readBy, userId]);
      persistInBackground(_store.put(_notices[i]), 'notice $noticeId');
    }
    return const Right(unit);
  }
}
