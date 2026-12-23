import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

class AuthRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Session? get currentSession => _client.auth.currentSession;

  // Login/logout par ye stream emit karta hai, Auth Gate isse sunta hai
  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    final res = await _client.auth.signUp(email: email, password: password);
    final user = res.user;
    if (user == null) {
      throw Exception('Sign up failed');
    }
    // profiles row: policy profiles_insert_own (auth.uid() = id) allow karti hai
    await _client.from('profiles').insert({
      'id': user.id,
      'full_name': fullName,
      'role': role,
    });
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<Profile> fetchMyProfile() async {
    final uid = _client.auth.currentUser!.id;
    final row =
        await _client.from('profiles').select().eq('id', uid).single();
    return Profile.fromMap(row);
  }
}