/// Concrete [AuthRepository] — wraps the data source in [guard] and maps DTOs
/// to domain entities.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<Either<Failure, AppUser?>> currentUser() =>
      guard(() async => (await _remote.currentProfile())?.toEntity());

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) => guard(() async => (await _remote.signIn(email, password)).toEntity());

  @override
  Future<Either<Failure, AppUser>> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) => guard(() async => (await _remote.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
      )).toEntity());

  @override
  Future<Either<Failure, Unit>> signOut() =>
      guard(() => _remote.signOut().then((_) => unit));

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) => guard(
    () => _remote
        .changePassword(oldPassword: oldPassword, newPassword: newPassword)
        .then((_) => unit),
  );

  @override
  Stream<bool> authStateChanges() => _remote.authStateChanges();
}
