/// Talks to Supabase Auth + the `profiles` table. The only place in the auth
/// feature that imports the Supabase SDK.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../dtos/app_user_dto.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<AppUserDto?> currentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _fetchProfile(user.id);
  }

  Future<AppUserDto> signIn(String email, String password) async {
    final res = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final id = res.user!.id;
    return _fetchProfile(id);
  }

  Future<AppUserDto> signUp({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) async {
    final res = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'role': role.name},
    );
    final id = res.user!.id;
    return _fetchProfile(id);
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = _client.auth.currentUser;
    if (user?.email == null) {
      throw const AuthException('Your session has expired. Please sign in again.');
    }
    // Re-authentication prevents a borrowed, unlocked session from changing
    // credentials without knowing the existing password.
    try {
      await _client.auth.signInWithPassword(
        email: user!.email!,
        password: oldPassword,
      );
    } on AuthException {
      // GoTrue answers a bad password with "Invalid login credentials", which
      // reads as a broken session on a change-password form.
      throw const AuthException('Your current password is incorrect.');
    }
    // Writes the new password to the auth database; every later sign-in checks
    // against it, and other sessions keep working until their token expires.
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Emits `true` when authenticated, `false` otherwise.
  Stream<bool> authStateChanges() =>
      _client.auth.onAuthStateChange.map((s) => s.session != null);

  Future<AppUserDto> _fetchProfile(String id) async {
    final row = await _client
        .from(Tables.profiles)
        .select()
        .eq('id', id)
        .single();
    return AppUserDto.fromJson(row);
    
  }
}
