import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/auth_repository.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = AuthRepository();
    return StreamBuilder<AuthState>(
      stream: repo.authChanges,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? repo.currentSession;
        if (session == null) {
          return const LoginScreen();
        }
        // Home (Visit Feed) abhi banana hai, tab tak placeholder
        return const HomeScreen();
      },
    );
  }
}