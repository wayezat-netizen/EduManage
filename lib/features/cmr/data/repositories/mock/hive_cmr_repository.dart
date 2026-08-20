/// Offline [CmrRepository] — the sheet is persisted in a Hive box so a
/// teacher's monthly entry survives closing the app when Supabase is not
/// configured or not reachable.
///
/// One box entry per sheet (class/month/subject), holding that sheet's rows,
/// which makes "load this month's CMR" a single keyed read.
library;

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/cmr_record.dart';
import '../../../domain/repositories/cmr_repository.dart';

/// The box key for one sheet. Sanitised so a subject containing the separator
/// cannot collide with a different sheet.
String cmrStorageKey(CmrSheetKey key) {
  String clean(String s) => s.replaceAll('|', '/').trim().toLowerCase();
  return '${clean(key.classId)}|${clean(key.month)}|${clean(key.subjectName)}';
}

class HiveCmrRepository implements CmrRepository {
  final _store = JsonListStore<CmrRecord>(
    HiveBoxes.classManagementReports,
    encode: (r) => r.toJson(),
    decode: CmrRecord.fromJson,
  );

  @override
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key) async {
    final rows = _store.read(cmrStorageKey(key));
    return rows..sort((a, b) => a.serialNo.compareTo(b.serialNo));
  }

  @override
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records) async {
    final storageKey = cmrStorageKey(key);
    // Rows the teacher blanked out are dropped rather than stored as empty
    // shells, and an emptied sheet deletes its entry entirely — otherwise a
    // cleared CMR would keep reloading its old contents.
    final keep = records.where((r) => !r.isBlank).toList()
      ..sort((a, b) => a.serialNo.compareTo(b.serialNo));
    if (keep.isEmpty) {
      await _store.delete(storageKey);
      return;
    }
    await _store.put(storageKey, keep);
  }
}
