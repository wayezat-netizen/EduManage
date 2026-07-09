/// Generic Supabase CRUD data source — written ONCE, subclassed per entity.
///
/// RLS already scopes every query by `school_id` + role, so this class never
/// adds a manual tenant filter. A concrete data source is a ~3-line subclass:
///
/// ```dart
/// class StudentRemoteDataSource extends BaseRemoteDataSource<StudentDto> {
///   StudentRemoteDataSource(super.client)
///       : super(table: Tables.students, fromJson: StudentDto.fromJson);
/// }
/// ```
library;

import 'package:supabase_flutter/supabase_flutter.dart';

abstract class BaseRemoteDataSource<T> {
  BaseRemoteDataSource(
    this.client, {
    required this.table,
    required this._fromJson,
  });

  final SupabaseClient client;
  final String table;
  final T Function(Map<String, dynamic>) _fromJson;

  /// Fetch a page of rows. Soft-deleted rows are excluded by default.
  Future<List<T>> fetchAll({
    int? page,
    int size = 20,
    String orderBy = 'created_at',
    bool ascending = false,
  }) async {
    var query = client.from(table).select().isFilter('deleted_at', null);
    final transformed = query.order(orderBy, ascending: ascending);
    final rows = page == null
        ? await transformed
        : await transformed.range(page * size, page * size + size - 1);
    return rows.map((e) => _fromJson(e)).toList();
  }

  Future<T?> fetchById(String id) async {
    final row =
        await client.from(table).select().eq('id', id).maybeSingle();
    return row == null ? null : _fromJson(row);
  }

  Future<T> insert(Map<String, dynamic> data) async =>
      _fromJson(await client.from(table).insert(data).select().single());

  Future<T> update(String id, Map<String, dynamic> data) async => _fromJson(
        await client.from(table).update(data).eq('id', id).select().single(),
      );

  /// Soft delete — flips `deleted_at`. Hard deletes are intentionally absent.
  Future<void> softDelete(String id) => client
      .from(table)
      .update({'deleted_at': DateTime.now().toIso8601String()}).eq('id', id);

  /// Realtime stream of the table (RLS-scoped). Used by notices, messaging,
  /// live attendance dashboards.
  Stream<List<T>> watch() => client
      .from(table)
      .stream(primaryKey: ['id']).map((rows) => rows.map(_fromJson).toList());
}
