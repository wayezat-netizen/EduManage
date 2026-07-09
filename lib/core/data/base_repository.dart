/// Generic repository — wraps a [BaseRemoteDataSource] and applies [guard] so
/// every method returns `Either<Failure, T>`. Written once, reused by all
/// entity repositories.
///
/// Domain-layer repository *interfaces* live in each feature's `domain/`; the
/// concrete implementations extend this base to inherit uniform CRUD + error
/// handling.
library;

import 'package:fpdart/fpdart.dart';

import '../error/failure.dart';
import '../network/guard.dart';
import 'base_remote_data_source.dart';

abstract class BaseRepository<T> {
  const BaseRepository(this.dataSource);

  final BaseRemoteDataSource<T> dataSource;

  Future<Either<Failure, List<T>>> fetchAll({int? page, int size = 20}) =>
      guard(() => dataSource.fetchAll(page: page, size: size));

  Future<Either<Failure, T?>> fetchById(String id) =>
      guard(() => dataSource.fetchById(id));

  Future<Either<Failure, T>> create(Map<String, dynamic> data) =>
      guard(() => dataSource.insert(data));

  Future<Either<Failure, T>> update(String id, Map<String, dynamic> data) =>
      guard(() => dataSource.update(id, data));

  Future<Either<Failure, Unit>> delete(String id) =>
      guard(() => dataSource.softDelete(id).then((_) => unit));

  /// RLS-scoped realtime stream (does not go through [guard] — callers handle
  /// stream errors in the presentation layer).
  Stream<List<T>> watch() => dataSource.watch();
}
