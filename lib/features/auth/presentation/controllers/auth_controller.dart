/// Auth providers + the global session controller the router watches.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  Future<Failure?> signIn(String email, String password) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signIn(email: email, password: password);
    return result.match(
      (failure) {
        state = AsyncError(failure, StackTrace.current);
        return failure;
      },
      (user) {
        state = AsyncData(user);
        return null;
      },
    );
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);