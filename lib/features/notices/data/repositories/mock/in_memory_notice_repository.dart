/// Phase-1 in-memory [NoticeRepository] — canned notices, no backend. Swapped
/// for a Supabase-backed impl (with realtime) in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/notice.dart';
import '../../../domain/repositories/notice_repository.dart';

class InMemoryNoticeRepository implements NoticeRepository {
  @override
  Future<Either<Failure, List<Notice>>> fetchNotices() async {
    final now = DateTime.now();
    DateTime ago(int days) => now.subtract(Duration(days: days));
    final notices = [
      Notice(
        id: 'ntc-01',
        schoolId: 'demo-school',
        title: 'Parent-Teacher Meeting',
        body: 'PTM for all classes is scheduled for this Saturday, 9:00 AM.',
        publishedAt: ago(1),
        pinned: true,
      ),
      Notice(
        id: 'ntc-02',
        schoolId: 'demo-school',
        title: 'Mid-Term Exams Schedule',
        body: 'Mid-term examinations begin next Monday. Datesheet on the board.',
        publishedAt: ago(3),
        audience: 'students',
      ),
      Notice(
        id: 'ntc-03',
        schoolId: 'demo-school',
        title: 'Fee Submission Reminder',
        body: 'July fee challans are due by the 10th. Kindly clear dues on time.',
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
    // Pinned first, then newest.
    notices.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.publishedAt.compareTo(a.publishedAt);
    });
    return Right(notices);
  }
}
