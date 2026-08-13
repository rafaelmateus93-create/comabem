import 'package:flutter/material.dart';

import '../core/auth_onboarding.dart';
import '../data/db.dart';
import '../models/profile.dart';
import 'auth_page.dart';
import 'home_shell.dart';
import 'onboarding_page.dart';

typedef ProfileLoader = Future<Profile?> Function();
typedef SessionSignOut = Future<void> Function();
typedef SessionReader = bool Function();
typedef UserMetadataReader = Map<String, dynamic>? Function();
typedef ProfileAppBuilder =
    Widget Function(Profile profile, VoidCallback onProfileChanged);

/// Decide qual tela mostrar: login ou o fluxo autenticado.
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    this.authStateChanges,
    this.hasSession,
    this.authenticatedBuilder,
  });

  final Stream<Object?>? authStateChanges;
  final SessionReader? hasSession;
  final WidgetBuilder? authenticatedBuilder;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Object?>(
      stream: authStateChanges ?? supa.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final sessionExists =
            hasSession?.call() ?? supa.auth.currentSession != null;
        if (!sessionExists) return const AuthPage();
        return authenticatedBuilder?.call(context) ?? const ProfileGate();
      },
    );
  }
}

class ProfileGate extends StatefulWidget {
  const ProfileGate({
    super.key,
    this.loadProfile,
    this.signOut,
    this.userMetadata,
    this.appBuilder,
    this.saveProfile,
    this.clearOnboardingPending,
    this.currentUserId,
  });

  final ProfileLoader? loadProfile;
  final SessionSignOut? signOut;
  final UserMetadataReader? userMetadata;
  final ProfileAppBuilder? appBuilder;
  final ProfileSaver? saveProfile;
  final OnboardingPendingClearer? clearOnboardingPending;
  final CurrentUserIdReader? currentUserId;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late Future<Profile?> _future;

  ProfileLoader get _profileLoader =>
      widget.loadProfile ?? () => ProfileRepo().fetch();

  SessionSignOut get _sessionSignOut =>
      widget.signOut ?? () => supa.auth.signOut();

  bool get _isOnboardingPending {
    final metadata = widget.userMetadata != null
        ? widget.userMetadata!()
        : supa.auth.currentUser?.userMetadata;
    return hasPendingOnboarding(metadata);
  }

  Future<Profile?> _loadProfileOrClearSession() async {
    final profile = await _profileLoader();
    if (profile == null && !_isOnboardingPending) {
      await _sessionSignOut();
    }
    return profile;
  }

  @override
  void initState() {
    super.initState();
    _future = _loadProfileOrClearSession();
  }

  void _reload() {
    setState(() {
      _future = _loadProfileOrClearSession();
    });
  }

  Future<void> _signOutFromError() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _sessionSignOut();
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Não foi possível sair da conta: $error')),
        );
      }
    }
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
                      onPressed: _signOutFromError,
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
          if (_isOnboardingPending) {
            return OnboardingPage(
              onSaved: _reload,
              saveProfile: widget.saveProfile,
              clearOnboardingPending: widget.clearOnboardingPending,
              currentUserId: widget.currentUserId,
            );
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return widget.appBuilder?.call(profile, _reload) ??
            HomeShell(profile: profile, onProfileChanged: _reload);
      },
    );
  }
}
