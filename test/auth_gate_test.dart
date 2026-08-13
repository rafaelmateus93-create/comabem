import 'dart:async';

import 'package:comabem/core/auth_onboarding.dart';
import 'package:comabem/models/profile.dart';
import 'package:comabem/pages/auth_gate.dart';
import 'package:comabem/pages/auth_page.dart';
import 'package:comabem/pages/onboarding_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sem sessao mostra a tela de login', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          authStateChanges: const Stream<Object?>.empty(),
          hasSession: () => false,
        ),
      ),
    );

    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.byType(ProfileGate), findsNothing);
  });

  testWidgets('sessao com perfil abre o aplicativo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileGate(
          loadProfile: () async => _profile(),
          signOut: () async {},
          appBuilder: (profile, onProfileChanged) =>
              Scaffold(body: Text('Aplicativo de ${profile.name}')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aplicativo de Rafael'), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
  });

  testWidgets(
    'sessao sem perfil e sem marcador encerra uma vez e volta ao login',
    (tester) async {
      final authChanges = StreamController<Object?>();
      addTearDown(authChanges.close);
      var hasSession = true;
      var signOutCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            authStateChanges: authChanges.stream,
            hasSession: () => hasSession,
            authenticatedBuilder: (context) => ProfileGate(
              loadProfile: () async => null,
              userMetadata: () => const {},
              signOut: () async {
                signOutCalls++;
                hasSession = false;
                authChanges.add(null);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(signOutCalls, 1);
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.byType(OnboardingPage), findsNothing);
    },
  );

  testWidgets(
    'sessao nova sem perfil e com marcador abre onboarding sem logout',
    (tester) async {
      var signOutCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileGate(
            loadProfile: () async => null,
            userMetadata: () => const {onboardingPendingMetadataKey: true},
            signOut: () async => signOutCalls++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(signOutCalls, 0);
    },
  );

  testWidgets(
    'concluir onboarding limpa marcador e recarrega perfil no aplicativo',
    (tester) async {
      Profile? savedProfile;
      var pending = true;
      final operations = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileGate(
            loadProfile: () async => savedProfile,
            userMetadata: () => {onboardingPendingMetadataKey: pending},
            signOut: () async {},
            currentUserId: () => 'user-123',
            saveProfile: (profile) async {
              operations.add('save');
              savedProfile = profile;
            },
            clearOnboardingPending: () async {
              operations.add('clear');
              pending = false;
            },
            appBuilder: (profile, onProfileChanged) =>
                Scaffold(body: Text('Aplicativo de ${profile.name}')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingPage), findsOneWidget);

      await _enterText(tester, 'Seu nome', 'Rafael');
      await _enterText(tester, 'Idade', '35');
      await _enterText(tester, 'Altura (cm)', '180');
      await _enterText(tester, 'Peso (kg)', '80');
      await _enterText(tester, 'Proteína (g) — a meta mais importante', '160');
      await _enterText(tester, 'Calorias (kcal)', '2400');
      await _enterText(tester, 'Água (ml)', '2800');
      await _enterText(tester, 'Carboidrato (g)', '260');
      await _enterText(tester, 'Gordura (g)', '70');

      final saveButton = find.widgetWithText(FilledButton, 'Começar a usar');
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(operations, ['save', 'clear']);
      expect(pending, isFalse);
      expect(savedProfile?.id, 'user-123');
      expect(find.text('Aplicativo de Rafael'), findsOneWidget);
      expect(find.byType(OnboardingPage), findsNothing);
    },
  );

  testWidgets('erro de perfil permite tentar novamente', (tester) async {
    var attempts = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileGate(
          loadProfile: () async {
            attempts++;
            if (attempts == 1) throw Exception('rede indisponivel');
            return _profile();
          },
          signOut: () async {},
          appBuilder: (profile, onProfileChanged) =>
              const Scaffold(body: Text('Aplicativo recarregado')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar novamente'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Aplicativo recarregado'), findsOneWidget);
  });

  testWidgets(
    'sair na tela de erro usa callback injetado e trata falha assincrona',
    (tester) async {
      var signOutCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileGate(
            loadProfile: () async => throw Exception('rede indisponivel'),
            signOut: () async {
              signOutCalls++;
              throw Exception('logout indisponivel');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();

      expect(signOutCalls, 1);
      expect(
        find.textContaining('Não foi possível sair da conta'),
        findsOneWidget,
      );
    },
  );
}

Future<void> _enterText(WidgetTester tester, String label, String value) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}

Profile _profile() => Profile(
  id: 'user-123',
  name: 'Rafael',
  sex: 'M',
  age: 35,
  heightCm: 180,
  weightKg: 80,
  activity: 'moderado',
  goal: 'manter',
  kcalTarget: 2400,
  proteinTarget: 160,
  carbsTarget: 260,
  fatTarget: 70,
  waterTargetMl: 2800,
);
