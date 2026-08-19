/// Auth providers + the global session controller the router watches.
library;

import 'dart:io' as io;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/error/failure.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../students/presentation/controllers/student_providers.dart' as std_prov;
import '../../../teachers/presentation/controllers/staff_providers.dart' as staff_prov;
import '../../../students/domain/repositories/student_repository.dart' show StudentInput;
import '../../../teachers/domain/entities/staff.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart' as mock_roster;

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(supabaseClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => (AppConfig.isConfigured && supabaseIsReady)
      ? AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider))
      : MockAuthRepository(),
);

class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repo = ref.watch(authRepositoryProvider);

    // Only react to sign-out events here. Sign-in is handled directly by
    // signIn() setting state itself — invalidating on every auth event
    // caused an infinite refetch loop.
    final sub = repo.authStateChanges().listen((isAuthenticated) {
      // Never overwrite a failure that signIn() has just published. Rejecting a
      // wrong-portal login signs the session back out, and this listener —
      // delivered a microtask later, so `await`ing the sign-out is not enough —
      // used to replace that AsyncError with AsyncData(null). Both mean "not
      // signed in" to the router, but only the error carries the reason.
      if (!isAuthenticated && state is! AsyncError) {
        state = const AsyncData(null);
      }
    });
    ref.onDispose(sub.cancel);

    final result = await repo.currentUser();
    return result.getOrElse((_) => null);
  }

  Future<Failure?> signIn(String email, String password, {AppRole? expectedRole}) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signIn(email: email, password: password);

    final failure = result.getLeft().toNullable();
    if (failure != null) {
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }

    final user = result.getOrElse((_) => throw StateError('unreachable'));
    // Wrong portal (e.g. student credentials on the Teacher login) — reject
    // even though the email/password themselves were valid.
    if (expectedRole != null && user.role != expectedRole) {
      // Awaited, and the error state is set AFTER it lands. Fire-and-forget
      // let the `authStateChanges` listener in build() run late and overwrite
      // the AsyncError with AsyncData(null), so the controller's own state no
      // longer reflected the failure.
      await repo.signOut();
      const rejected = AuthFailure(
        'Invalid email or password for this portal.',
      );
      state = AsyncError(rejected, StackTrace.current);
      return rejected;
    }

    // Check if the user is logging in with a default password.
    final defaultPasswords = {
      'admin123',
      'teacher123',
      'student123',
      'ayesha123',
      'wayez123',
      'hafsa123',
      'ayeshanaeem123',
      'wayezamir123',
      'hafsaeman123',
      'teacher@123',
      'admin@123',
      'student@123',
      'finance@123',
    };
    final isDefault = defaultPasswords.contains(password.toLowerCase()) ||
        password.toLowerCase() == email.split('@').first.toLowerCase();

    final isTesting = !kIsWeb && io.Platform.environment.containsKey('FLUTTER_TEST');
    // In the live app this flag is stored in the protected profile row. The
    // password-pattern fallback is kept only for offline demo accounts.
    final mustChange = AppConfig.isConfigured
        ? user.needsPasswordChange
        : isDefault && !isTesting;
    final resolvedUser = user.copyWith(needsPasswordChange: mustChange);
    // A fresh session must not inherit the previous one's roster/queue caches,
    // nor the backend those caches resolved against.
    _clearSessionScopedCaches();
    state = AsyncData(resolvedUser);
    return null;
  }

  Future<Failure?> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signUp(
      email: email,
      password: password,
      fullName: fullName,
      role: role,
    );
    return result.match(
      (failure) {
        state = AsyncError(failure, StackTrace.current);
        return failure;
      },
      (user) async {
        if (!AppConfig.isConfigured) {
          if (role == AppRole.student) {
            final studentRepo = ref.read(std_prov.studentRepositoryProvider);
            final parts = fullName.split(' ');
            final firstName = parts.first;
            final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
            final roll = 'R-${100 + (email.hashCode.abs() % 900)}';
            final reg = 'REG-${1000 + (email.hashCode.abs() % 9000)}';
            final classId = 'class-9a'; // Default to Class 9 - A (Board) so they have subjects
            
            // Add student to the mock database box
            await studentRepo.addStudent(StudentInput(
              fullName: fullName,
              firstName: firstName,
              lastName: lastName,
              email: email,
              gender: 'Female',
              dateOfBirth: DateTime(2010, 5, 20),
              rollNumber: roll,
              registrationNumber: reg,
              classId: classId,
              sectionId: 'sec-board',
              admissionDate: DateTime.now(),
              entryTestDate: DateTime.now(),
              entryTestResult: 'PASS',
              marksPercent: 85.0,
              fatherName: 'Father of $fullName',
              guardianPhone: '0300-1234567',
            ));

            // Also inject the student to the active roster list in mock_attendance_data
            final studentId = 'std-${email.split("@").first}';
            mock_roster.additionalRosterStudents.add(mock_roster.ExtraRosterStudent(
              studentId: studentId,
              studentName: fullName,
              rollNo: roll,
              classId: classId,
            ));
          } else if (role == AppRole.teacher) {
            final staffRepo = ref.read(staff_prov.staffRepositoryProvider);
            final parts = fullName.split(' ');
            final firstName = parts.first;
            final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
            
            // Add teacher to the mock database
            await staffRepo.addStaff(Staff(
              id: '', // Auto-assigned by repo
              schoolId: 'demo-school',
              fullName: fullName,
              firstName: firstName,
              lastName: lastName,
              post: 'TEACHER',
              privilege: StaffPrivilege.none,
              status: StaffStatus.active,
              email: email,
              phone: '0300-7654321',
              gender: 'Female',
              joiningDate: DateTime.now(),
              username: email.split('@').first,
              password: password,
            ));
          }
        }
        state = AsyncData(user);
        return null;
      },
    );
  }

  /// Updates the signed-in user's display name / email and immediately
  /// reflects it everywhere the state is watched (header greeting, avatar
  /// initials, profile menu). This updates local session state so the UI is
  /// interactive right now.
  ///
  /// TODO (Supabase): once `AppConfig.isConfigured` is true, also persist
  /// this to your `profiles` table / Supabase auth user, e.g.:
  ///   await ref.read(authRepositoryProvider).updateProfile(
  ///     fullName: fullName,
  ///     email: email,
  ///   );
  /// Call that BEFORE updating local `state` below, and surface any Failure
  /// to the caller so the dialog can show an error instead of "Profile
  /// updated".
  Future<void> updateProfile({
    required String fullName,
    required String email,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(fullName: fullName, email: email));
  }

  /// Drops every cache that is scoped to the signed-in identity.
  ///
  /// The roster, admission queue and transfer providers are deliberately
  /// non-autoDispose so that a write on one screen is visible on the next, but
  /// that also means they survive a sign-out — the next user would otherwise
  /// open the portal on the previous user's data, and writes would still be
  /// routed to the backend the previous session resolved to.
  void _clearSessionScopedCaches() {
    ref.invalidate(std_prov.studentRepositoryProvider);
    ref.invalidate(std_prov.registrationRepositoryProvider);
    ref.invalidate(std_prov.transferRepositoryProvider);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
    _clearSessionScopedCaches();
  }

  Future<Failure?> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final result = await ref.read(authRepositoryProvider).changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    return result.match(
      (failure) => failure,
      (_) {
        final current = state.valueOrNull;
        if (current != null) {
          state = AsyncData(current.copyWith(needsPasswordChange: false));
        }
        return null;
      },
    );
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);
