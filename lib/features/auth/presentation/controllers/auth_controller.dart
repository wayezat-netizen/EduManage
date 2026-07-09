/// Auth providers + the global session controller the router watches.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(supabaseClientProvider)),
);

/// Real Supabase auth when configured; otherwise the offline [MockAuthRepository]
/// (demo accounts) so the app runs without a backend. Selecting the mock here
/// also means [supabaseClientProvider] is never touched in offline mode.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppConfig.isConfigured
      ? AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider))
      : MockAuthRepository(),
);

/// The current signed-in user (or null). The router redirects based on this.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repo = ref.watch(authRepositoryProvider);

    // Rebuild whenever Supabase reports an auth state change.
    final sub = repo.authStateChanges().listen((_) => ref.invalidateSelf());
    ref.onDispose(sub.cancel);

    final result = await repo.currentUser();
    return result.getOrElse((_) => null);
  }

  Future<void> signIn(String email, String password) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signIn(email: email, password: password);
    state = result.match(
      (failure) => AsyncError(failure, StackTrace.current),
      AsyncData.new,
    );
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    ref.invalidateSelf();
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);
