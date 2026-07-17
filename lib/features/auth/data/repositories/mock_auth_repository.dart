/// Offline/mock [AuthRepository] — signs in against a small set of demo users
/// so the whole app runs without a Supabase backend (build_plan Phase 1). Wired
/// automatically when `--dart-define` credentials are absent (see
/// `AppConfig.isConfigured` / `authRepositoryProvider`).
///
/// Adapted from Ayesha's `MockAuthService` demo accounts, re-expressed against
/// this repo's [AuthRepository] interface + [AppUser] entity so login drives the
/// real router/role shells.
library;

import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// A demo credential + the profile it maps to.
class DemoAccount {
  const DemoAccount({
    required this.email,
    required this.password,
    required this.user,
  });

  final String email;
  final String password;
  final AppUser user;
}

/// The demo accounts — one per role in the 4-role model.
const demoAccounts = <DemoAccount>[
  DemoAccount(
    email: 'admin@edumanage.pk',
    password: 'admin123',
    user: AppUser(
      id: 'demo-admin',
      schoolId: 'demo-school',
      fullName: 'Ayesha Khan',
      email: 'admin@edumanage.pk',
      role: AppRole.admin,
    ),
  ),
  DemoAccount(
    email: 'teacher@edumanage.pk',
    password: 'teacher123',
    user: AppUser(
      id: 'demo-teacher',
      schoolId: 'demo-school',
      fullName: 'Ahmed Raza',
      email: 'teacher@edumanage.pk',
      role: AppRole.teacher,
    ),
  ),
  DemoAccount(
    email: 'student@edumanage.pk',
    password: 'student123',
    user: AppUser(
      id: 'demo-student',
      schoolId: 'demo-school',
      fullName: 'Ali Hassan',
      email: 'student@edumanage.pk',
      role: AppRole.student,
    ),
  ),
  // NOTE: no standalone Finance account. Finance is an ADMIN module (surfaced
  // under the admin "Fees & Finance" section), not a separate login. The
  // `AppRole.finance` value is retained in the enum for the DB `user_role` enum
  // + RLS (0005_finance.sql), but no one signs in as finance in the app.
];

class MockAuthRepository implements AuthRepository {
  final _authState = StreamController<bool>.broadcast();
  AppUser? _current;
  final Map<String, String> _passwords = {
    for (final account in demoAccounts) account.email: account.password,
  };

  @override
  Future<Either<Failure, AppUser?>> currentUser() async => Right(_current);

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    // Small delay so the loading state is visible, like a real request.
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final match = demoAccounts.where(
      (a) =>
          a.email.toLowerCase() == email.trim().toLowerCase() &&
          _passwords[a.email] == password,
    );
    if (match.isEmpty) {
      return const Left(AuthFailure('Invalid email or password.'));
    }
    _current = match.first.user;
    _authState.add(true);
    return Right(_current!);
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    _current = null;
    _authState.add(false);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = _current;
    if (user == null) return const Left(AuthFailure('Please sign in again.'));
    if (_passwords[user.email] != oldPassword) {
      return const Left(AuthFailure('Your current password is incorrect.'));
    }
    _passwords[user.email] = newPassword;
    return const Right(unit);
  }

  @override
  Stream<bool> authStateChanges() => _authState.stream;
}
