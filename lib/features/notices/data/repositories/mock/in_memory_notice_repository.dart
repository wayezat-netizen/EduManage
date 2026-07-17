/// Phase-1 in-memory [NoticeRepository] — canned notices, no backend. Now
/// mutable so Add Notice / Saved Notice work in the demo. Swapped for a
/// Supabase-backed impl (with realtime) in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/notice.dart';
import '../../../domain/repositories/notice_repository.dart';

class InMemoryNoticeRepository implements NoticeRepository {
  InMemoryNoticeRepository() : _notices = _seed();

  final List<Notice> _notices;
  var _seq = 100;

  static List<Notice> _seed() {
    final now = DateTime.now();
    DateTime ago(int days) => now.subtract(Duration(days: days));
    return [
      Notice(
        id: 'ntc-01',
        schoolId: 'demo-school',
        title: 'Parent-Teacher Meeting',
        body: 'PTM for all classes is scheduled for this Saturday, 9:00 AM.',
        publishedAt: ago(1),
        pinned: true,
        saved: true,
      ),
      Notice(
        id: 'ntc-02',
        schoolId: 'demo-school',
        title: 'Mid-Term Exams Schedule',
        body:
            'Mid-term examinations begin next Monday. Datesheet on the board.',
        publishedAt: ago(3),
        audience: 'students',
      ),
      Notice(
        id: 'ntc-03',
        schoolId: 'demo-school',
        title: 'Fee Submission Reminder',
        body:
            'July fee challans are due by the 10th. Kindly clear dues on time.',
        publishedAt: ago(5),
      ),
      Notice(
        id: 'ntc-04',
        schoolId: 'demo-school',
        title: 'Independence Day Holiday',
        body: 'The school will remain closed on 14th August.',
        publishedAt: ago(8),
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
    );
    _notices.add(notice);
    return Right(notice);
  }

  @override
  Future<Either<Failure, Unit>> toggleSaved(String noticeId) async {
    final i = _notices.indexWhere((n) => n.id == noticeId);
    if (i == -1) return const Left(ServerFailure('Notice not found.'));
    _notices[i] = _notices[i].copyWith(saved: !_notices[i].saved);
    return const Right(unit);
  }
}
