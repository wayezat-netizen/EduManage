/// A tiny persistence helper over a Hive box of JSON strings.
///
/// Repositories keep their in-memory list for fast reads, but route every
/// mutation through a [JsonBoxStore] so the collection is durable. Entities are
/// (de)serialised with hand-written `toJson`/`fromJson` mappers living in the
/// feature's `data/` layer (the same DTO-mapper convention finance already
/// uses) — no codegen dependency.
library;

import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

class JsonBoxStore<T> {
  JsonBoxStore(
    String boxName, {
    required this.encode,
    required this.decode,
    required this.idOf,
  }) : _box = Hive.box<String>(boxName);

  final Box<String> _box;
  final Map<String, dynamic> Function(T) encode;
  final T Function(Map<String, dynamic>) decode;
  final String Function(T) idOf;

  bool get isEmpty => _box.isEmpty;

  /// All persisted rows, decoded. Order is insertion order.
  List<T> readAll() {
    final out = <T>[];
    for (final raw in _box.values) {
      out.add(decode(jsonDecode(raw) as Map<String, dynamic>));
    }
    return out;
  }

  Future<void> put(T item) => _box.put(idOf(item), jsonEncode(encode(item)));

  Future<void> putAll(Iterable<T> items) => _box.putAll({
    for (final i in items) idOf(i): jsonEncode(encode(i)),
  });

  Future<void> delete(String id) => _box.delete(id);

  Future<void> clear() => _box.clear();

  /// Seed the box from [items] only when it is currently empty — keeps the demo
  /// populated on first launch without clobbering user-entered data on later
  /// launches.
  Future<void> seedIfEmpty(Iterable<T> items) async {
    if (_box.isEmpty) await putAll(items);
  }
}
