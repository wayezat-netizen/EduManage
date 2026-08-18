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
    // The Edge Function does what a client cannot: it verifies the current
    // password, updates it with the service role, and clears the server-owned
    // `needs_password_change` flag in one trusted step. Doing this client-side
    // (`auth.updateUser`) would change the password but leave that flag set,
    // so the forced-change screen would ask again on the next sign-in.
    try {
      await _client.functions.invoke(
        'change-password',
        body: {'oldPassword': oldPassword, 'newPassword': newPassword},
      );
    } on FunctionException catch (e) {
      // The function answers a refusal with `{"error": "..."}` and a 4xx, which
      // arrives here as a status code. Surface its own wording — "Current
      // password is incorrect" is the whole point of the round trip.
      final details = e.details;
      final message = details is Map && details['error'] is String
          ? details['error'] as String
          : 'Could not change your password. Please try again.';
      throw AuthException(message);
    }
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
