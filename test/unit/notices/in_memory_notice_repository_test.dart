import 'package:edumanage/features/notices/data/repositories/mock/in_memory_notice_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // Notices are now persisted to a Hive box; a clean set per case keeps
  // added/saved/read state from leaking between them.
  useHiveTestBoxes();

  group('InMemoryNoticeRepository', () {
    test('returns notices with pinned ones first, then newest', () async {
      final repo = InMemoryNoticeRepository();
      final notices = (await repo.fetchNotices()).getOrElse((_) => []);

      expect(notices, isNotEmpty);
      expect(notices.first.pinned, isTrue);

      // Non-pinned tail is sorted newest-first.
      final tail = notices.where((n) => !n.pinned).toList();
      for (var i = 1; i < tail.length; i++) {
        expect(
          tail[i - 1].publishedAt.isAfter(tail[i].publishedAt) ||
              tail[i - 1].publishedAt.isAtSameMomentAs(tail[i].publishedAt),
          isTrue,
        );
      }
    });
  });
}
