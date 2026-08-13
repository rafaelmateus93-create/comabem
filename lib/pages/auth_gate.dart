import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/db.dart';
import '../models/profile.dart';
import 'auth_page.dart';
import 'home_shell.dart';

typedef ProfileLoader = Future<Profile?> Function();
typedef SessionSignOut = Future<void> Function();

/// Decide qual tela mostrar: login ou o app.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supa.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supa.auth.currentSession;
        if (session == null) return const AuthPage();
        return const ProfileGate();
      },
    );
  }
}

class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key, this.loadProfile, this.signOut});

  final ProfileLoader? loadProfile;
  final SessionSignOut? signOut;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late Future<Profile?> _future;

  Future<Profile?> _loadProfileOrClearSession() async {
    final loader = widget.loadProfile ?? () => ProfileRepo().fetch();
    final signOut = widget.signOut ?? () => supa.auth.signOut();
    final profile = await loader();
    if (profile == null) await signOut();
    return profile;
  }

  @override
  void initState() {
    super.initState();
    _future = _loadProfileOrClearSession();
  }

  void _reload() {
    setState(() => _future = _loadProfileOrClearSession());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Profile?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Não foi possível carregar seu perfil.\n'
                      'Verifique sua conexão.\n\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _reload,
                      child: const Text('Tentar novamente'),
                    ),
                    TextButton(
                      onPressed: () => supa.auth.signOut(),
                      child: const Text('Sair da conta'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final profile = snapshot.data;
        if (profile == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return HomeShell(profile: profile, onProfileChanged: _reload);
      },
    );
  }
}
