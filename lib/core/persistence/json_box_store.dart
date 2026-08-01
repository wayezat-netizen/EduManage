/// A tiny persistence helper over a Hive box of JSON strings.
///
/// Repositories keep their in-memory list for fast reads, but route every
/// mutation through a [JsonBoxStore] so the collection is durable. Entities are
/// (de)serialised with hand-written `toJson`/`fromJson` mappers living in the
/// feature's `data/` layer (the same DTO-mapper convention finance already
/// uses) — no codegen dependency.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Fire-and-forget a durability write.
///
/// These repositories keep an in-memory list as the read model and treat the
/// Hive box as a durable mirror of it. The list is already updated by the time
/// this is called, so awaiting the disk write would only put file I/O latency
/// inside the button handler that triggered it — every notice posted, message
/// sent and attendance sheet saved would block on a flush before the UI
/// responded.
///
/// Hive serialises writes per box, so ordering is preserved without the await.
/// A failure is surfaced in debug rather than swallowed silently.
void persistInBackground(Future<void> write, String what) {
  write.catchError((Object e, StackTrace s) {
    if (kDebugMode) debugPrint('Failed to persist $what: $e');
  });
}

class JsonBoxStore<T> {
  JsonBoxStore(
    this._boxName, {
    required this.encode,
    required this.decode,
    required this.idOf,
  });

  final String _boxName;

  /// Resolved per access rather than captured at construction: a store held in
  /// a `static final` (or built before bootstrap finished) would otherwise keep
  /// a handle to a box that has since been closed and reopened.
  ///
  /// Null when bootstrap could not open this box (corrupt store, full disk,
  /// IndexedDB blocked). Every method below degrades to memory-only rather than
  /// throwing, so the app still runs — see [initHive].
  Box<String>? get _box =>
      Hive.isBoxOpen(_boxName) ? Hive.box<String>(_boxName) : null;

  final Map<String, dynamic> Function(T) encode;
  final T Function(Map<String, dynamic>) decode;
  final String Function(T) idOf;

  bool get isEmpty => _box?.isEmpty ?? true;

  /// Insertion ordinal, written alongside each row.
  ///
  /// Hive's `Box.values` yields rows ordered **by key**, not by the order they
  /// were written — so a persisted collection came back alphabetised by id
  /// rather than in the order the app created it. That silently reordered
  /// every list built from a box (seeded exam lists, dropdown options, table
  /// rows) the moment persistence was switched on. Recording the ordinal and
  /// sorting by it on read restores true insertion order.
  static const _ordKey = '_ord';

  int? _nextOrd;

  /// Highest ordinal currently in the box, so new writes continue past it.
  int _resolveNextOrd() {
    var highest = -1;
    for (final raw in _box?.values ?? const <String>[]) {
      try {
        final ord = (jsonDecode(raw) as Map<String, dynamic>)[_ordKey];
        if (ord is int && ord > highest) highest = ord;
      } catch (_) {
        continue;
      }
    }
    return highest + 1;
  }

  /// The ordinal already recorded for [id], so rewriting a row keeps its place
  /// in the list instead of jumping to the end.
  int? _existingOrd(String id) {
    final raw = _box?.get(id);
    if (raw == null) return null;
    try {
      final ord = (jsonDecode(raw) as Map<String, dynamic>)[_ordKey];
      return ord is int ? ord : null;
    } catch (_) {
      return null;
    }
  }

  String _encodeWithOrd(T item, int ord) =>
      jsonEncode({...encode(item), _ordKey: ord});

  /// All persisted rows, decoded, in the order they were written.
  ///
  /// A row that fails to decode (written by a build whose entity had a
  /// different shape) is skipped instead of throwing. This runs inside
  /// repository constructors, which Riverpod builds synchronously during the
  /// first frame — an exception here would take down the whole app on launch
  /// rather than losing one record.
  List<T> readAll() {
    final rows = <(int, T)>[];
    for (final raw in _box?.values ?? const <String>[]) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final ord = json[_ordKey];
        // Rows written before ordinals existed sort first, keeping the order
        // they already had rather than being shuffled by an upgrade.
        rows.add((ord is int ? ord : -1, decode(json)));
      } catch (_) {
        continue;
      }
    }
    // Stable sort: equal ordinals (i.e. legacy rows) keep their relative order.
    rows.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final r in rows) r.$2];
  }

  /// Ordinal to write for [id]: the one it already has, or the next free one.
  int _ordFor(String id) {
    final existing = _existingOrd(id);
    if (existing != null) return existing;
    final next = _nextOrd ?? _resolveNextOrd();
    _nextOrd = next + 1;
    return next;
  }

  Future<void> put(T item) async {
    final box = _box;
    if (box == null) return;
    final id = idOf(item);
    await box.put(id, _encodeWithOrd(item, _ordFor(id)));
  }

  Future<void> putAll(Iterable<T> items) async {
    final box = _box;
    if (box == null) return;
    final entries = <String, String>{};
    for (final item in items) {
      final id = idOf(item);
      entries[id] = _encodeWithOrd(item, _ordFor(id));
    }
    await box.putAll(entries);
  }

  Future<void> delete(String id) async => _box?.delete(id);

  Future<void> clear() async => _box?.clear();

  /// Seed the box from [items] only when it is currently empty — keeps the demo
  /// populated on first launch without clobbering user-entered data on later
  /// launches.
  Future<void> seedIfEmpty(Iterable<T> items) async {
    if (isEmpty) await putAll(items);
  }
}

/// A Hive box holding a *list* of entities under each key.
///
/// [JsonBoxStore] models "one row per id" collections. Some repositories are
/// instead keyed maps — a day's attendance for a class, the results of one
/// exam, a class's homework — where the natural unit of storage is the whole
/// list under a composite key. Persisting those through [JsonBoxStore] would
/// mean inventing a synthetic id per row; this keeps the repository's existing
/// in-memory shape and just makes it durable.
class JsonListStore<T> {
  JsonListStore(
    this._boxName, {
    required this.encode,
    required this.decode,
  });

  final String _boxName;

  /// Resolved per access, null when unavailable — see [JsonBoxStore._box].
  Box<String>? get _box =>
      Hive.isBoxOpen(_boxName) ? Hive.box<String>(_boxName) : null;

  final Map<String, dynamic> Function(T) encode;
  final T Function(Map<String, dynamic>) decode;

  bool get isEmpty => _box?.isEmpty ?? true;

  /// Every persisted key with its decoded list.
  ///
  /// A row that fails to decode (an entity whose shape changed between builds)
  /// is skipped rather than taking the whole repository down at construction —
  /// the module degrades to "that entry is missing", never to a blank app.
  Map<String, List<T>> readAll() {
    final out = <String, List<T>>{};
    final box = _box;
    if (box == null) return out;
    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw == null) continue;
      try {
        final decoded = (jsonDecode(raw) as List)
            .map((e) => decode(Map<String, dynamic>.from(e as Map)))
            .toList();
        out['$key'] = decoded;
      } catch (_) {
        continue;
      }
    }
    return out;
  }

  /// The decoded list stored under [key], or an empty list if absent/undecodable.
  ///
  /// Prefer this over [readAll] when a box holds several independently-typed
  /// lists under known keys — [readAll] would try this store's decoder on the
  /// other keys too.
  List<T> read(String key) {
    final raw = _box?.get(key);
    if (raw == null) return <T>[];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => decode(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return <T>[];
    }
  }

  Future<void> put(String key, List<T> items) async =>
      _box?.put(key, jsonEncode([for (final i in items) encode(i)]));

  Future<void> delete(String key) async => _box?.delete(key);

  Future<void> clear() async => _box?.clear();
}
