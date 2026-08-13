import 'package:comabem/pages/auth_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('encerra uma vez a sessão quando o perfil não existe', (
    tester,
  ) async {
    var signOutCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileGate(
          loadProfile: () async => null,
          signOut: () async => signOutCalls++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(signOutCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
