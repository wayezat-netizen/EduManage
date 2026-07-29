/// Repository interface (domain layer). The implementation lives in `data/`.
/// Presentation depends on this abstraction, never on Supabase directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../entities/app_user.dart';

abstract class AuthRepository {
  /// The current signed-in user, or null if signed out.
  Future<Either<Failure, AppUser?>> currentUser();

  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  });

  Future<Either<Failure, AppUser>> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  });

  Future<Either<Failure, Unit>> signOut();

  /// Re-authenticates with [oldPassword] before changing the current user's
  /// password. Implementations must never retain plaintext credentials.
  Future<Either<Failure, Unit>> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  /// Emits on every auth state change (sign-in / sign-out / token refresh).
  Stream<bool> authStateChanges();
}
