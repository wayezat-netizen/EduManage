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

/// The demo accounts — one per role in the 4-role model + additional teacher/student accounts.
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
    email: 'ayesha@edumanage.pk',
    password: 'ayesha123',
    user: AppUser(
      id: 'demo-teacher-ayesha',
      schoolId: 'demo-school',
      fullName: 'Ayesha Khan',
      email: 'ayesha@edumanage.pk',
      role: AppRole.teacher,
    ),
  ),
  DemoAccount(
    email: 'wayez@edumanage.pk',
    password: 'wayez123',
    user: AppUser(
      id: 'demo-teacher-wayez',
      schoolId: 'demo-school',
      fullName: 'Wayez Ahmad',
      email: 'wayez@edumanage.pk',
      role: AppRole.teacher,
    ),
  ),
  DemoAccount(
    email: 'hafsa@edumanage.pk',
    password: 'hafsa123',
    user: AppUser(
      id: 'demo-teacher-hafsa',
      schoolId: 'demo-school',
      fullName: 'Hafsa Eman',
      email: 'hafsa@edumanage.pk',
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
  DemoAccount(
    email: 'ayeshanaeem@edumanage.pk',
    password: 'ayeshanaeem123',
    user: AppUser(
      id: 'demo-student-ayeshanaeem',
      schoolId: 'demo-school',
      fullName: 'Ayesha Naeem',
      email: 'ayeshanaeem@edumanage.pk',
      role: AppRole.student,
    ),
  ),
  DemoAccount(
    email: 'wayezamir@edumanage.pk',
    password: 'wayezamir123',
    user: AppUser(
      id: 'demo-student-wayezamir',
      schoolId: 'demo-school',
      fullName: 'Wayez Amir',
      email: 'wayezamir@edumanage.pk',
      role: AppRole.student,
    ),
  ),
  DemoAccount(
    email: 'hafsaeman@edumanage.pk',
    password: 'hafsaeman123',
    user: AppUser(
      id: 'demo-student-hafsaeman',
      schoolId: 'demo-school',
      fullName: 'Hafsa Eman',
      email: 'hafsaeman@edumanage.pk',
      role: AppRole.student,
    ),
  ),
  // NOTE: no standalone Finance account. Finance is an ADMIN module (surfaced
  // under the admin "Fees & Finance" section), not a separate login. The
  // `AppRole.finance` value is retained in the enum for the DB `user_role` enum
  // + RLS (0005_finance.sql), but no one signs in as finance in the app.
];

class MockAuthRepository implements AuthRepository {
  MockAuthRepository() : _accounts = List.from(demoAccounts);

  final _authState = StreamController<bool>.broadcast();
  AppUser? _current;
  final List<DemoAccount> _accounts;
  late final Map<String, String> _passwords = {
    for (final account in _accounts) account.email: account.password,
  };

  @override
  Future<Either<Failure, AppUser?>> currentUser() async => Right(_current);

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    // Brief pause so the button's loading state does not just flicker. Kept
    // deliberately short — this is fake latency, and every ms of it is felt.
    await Future<void>.delayed(const Duration(milliseconds: 120));

    final match = _accounts.where(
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
  Future<Either<Failure, AppUser>> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final id = role == AppRole.student
        ? 'std-${email.split('@').first}'
        : 'staff-${email.split('@').first}';
    final user = AppUser(
      id: id,
      schoolId: 'demo-school',
      fullName: fullName,
      email: email,
      role: role,
    );
    final demoAcc = DemoAccount(
      email: email,
      password: password,
      user: user,
    );
    _accounts.add(demoAcc);
    _passwords[email] = password;
    _current = user;
    _authState.add(true);
    return Right(user);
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
