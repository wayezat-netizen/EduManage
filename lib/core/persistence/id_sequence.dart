/// Crash-safe id sequencing for the offline repositories.
///
/// Every mock repository mints ids as `<prefix><n>` and keeps an `_seq`
/// counter. Those repositories are now durable (Hive / SharedPreferences), so a
/// counter that starts from a hardcoded constant on each launch will re-issue
/// ids that already exist on disk — and because the stores are keyed BY id, the
/// second write silently overwrites the first session's record.
///
/// [highestSequence] recovers the counter from the data itself: scan the ids
/// already loaded, take the largest numeric suffix, and start there. A
/// repository initialised this way can be restarted any number of times and
/// will never collide with what it previously wrote.
library;

/// The largest numeric suffix among [ids] that match [prefix], or [floor] if
/// none is larger.
///
/// Assign the result to the repository's `_seq` so the next `++_seq` lands
/// safely past every id already in the store:
///
/// ```dart
/// _seq = highestSequence(_students.map((s) => s.id), 'std-new-', floor: 100);
/// ```
///
/// [floor] preserves each repository's original starting point, so ids keep the
/// same shape as before on a first (empty) launch.
int highestSequence(
  Iterable<String> ids,
  String prefix, {
  int floor = 0,
}) {
  var highest = floor;
  for (final id in ids) {
    if (!id.startsWith(prefix)) continue;
    // Only a pure-numeric tail counts: `chal-001` yields 1, while an unrelated
    // id that merely shares the prefix (`trf-out-…` under a `trf-` scan) is
    // skipped rather than being parsed into a wrong, too-low number.
    final tail = id.substring(prefix.length);
    final n = int.tryParse(tail);
    if (n != null && n > highest) highest = n;
  }
  return highest;
}

/// [highestSequence] across several prefixes that share one counter (e.g. the
/// transfer repository mints both `trf-in-…` and `trf-out-…` from a single
/// `_seq`).
int highestSequenceAcross(
  Iterable<String> ids,
  List<String> prefixes, {
  int floor = 0,
}) {
  var highest = floor;
  for (final prefix in prefixes) {
    final n = highestSequence(ids, prefix, floor: floor);
    if (n > highest) highest = n;
  }
  return highest;
}

/// The largest number appearing as the LAST `-`-separated segment of [ids].
///
/// For ids whose variable part sits in the middle rather than the prefix —
/// the exam repository mints `exam-<classId>-<n>` and `exam-<curriculum>-<n>`,
/// so there is no single fixed prefix to scan. Segments that are not purely
/// numeric (the seeded `exam-…-mid` / `exam-…-final`) are ignored.
int highestTrailingSequence(Iterable<String> ids, {int floor = 0}) {
  var highest = floor;
  for (final id in ids) {
    final cut = id.lastIndexOf('-');
    if (cut < 0 || cut == id.length - 1) continue;
    final n = int.tryParse(id.substring(cut + 1));
    if (n != null && n > highest) highest = n;
  }
  return highest;
}
