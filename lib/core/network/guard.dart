/// The single error boundary for every remote call.
///
/// Wrap any Supabase interaction in `guard(() => ...)` and get back an
/// `Either<Failure, T>`. This is the only place exceptions are translated into
/// [Failure]s — repositories never write their own `try/catch`.
library;

import 'dart:async';
import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../error/failure.dart';

Future<Either<Failure, T>> guard<T>(Future<T> Function() run) async {
  try {
    return Right(await run());
  } on PostgrestException catch (e) {
    return Left(ServerFailure(e.message, code: e.code));
  } on AuthException catch (e) {
    return Left(AuthFailure(e.message));
  } on StorageException catch (e) {
    return Left(ServerFailure(e.message, code: e.statusCode));
  } on SocketException {
    return const Left(NetworkFailure());
  } on TimeoutException {
    return const Left(NetworkFailure('Request timed out.'));
  } catch (e) {
    return Left(UnknownFailure(e.toString()));
  }
}
