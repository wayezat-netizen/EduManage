/// Auth providers + the global session controller the router watches.
library;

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

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(supabaseClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppConfig.isConfigured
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
      if (!isAuthenticated) {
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
    return result.match(
      (failure) {
        state = AsyncError(failure, StackTrace.current);
        return failure;
      },
      (user) {
        // Wrong portal (e.g. student credentials on the Teacher login) — reject
        // even though the email/password themselves were valid.
        if (expectedRole != null && user.role != expectedRole) {
          repo.signOut();
          const failure = AuthFailure('Invalid email or password for this portal.');
          state = AsyncError(failure, StackTrace.current);
          return failure;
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

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }

  Future<Failure?> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final result = await ref.read(authRepositoryProvider).changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    return result.match((failure) => failure, (_) => null);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);
