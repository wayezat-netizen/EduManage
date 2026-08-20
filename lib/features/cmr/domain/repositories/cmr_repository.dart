/// Repository interface (domain layer) for the Class Management Report.
/// The implementations live in `data/` — presentation depends on this
/// abstraction, never on Supabase or Hive directly.
library;

import '../entities/cmr_record.dart';

abstract class CmrRepository {
  /// Every saved row for one sheet. An empty list is a real answer (nothing
  /// recorded for that class/month/subject yet), never an error.
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key);

  /// Writes the sheet. Saving is idempotent per student — re-saving a month
  /// updates the existing rows rather than appending a second copy of the
  /// class — and rows the teacher has cleared out are removed, so the stored
  /// sheet always matches what is on screen.
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records);
}
