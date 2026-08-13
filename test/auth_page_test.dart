import 'package:comabem/core/auth_onboarding.dart';
import 'package:comabem/pages/auth_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exibe a logo aprovada na tela de login', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    final approvedLogo = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.semanticLabel == 'Logo ComaBEM' &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/branding/comabem_logo.png',
    );
    expect(approvedLogo, findsOneWidget);
    expect(find.text('ComaBEM'), findsOneWidget);
  });

  testWidgets('criar conta envia marcador explicito de onboarding pendente', (
    tester,
  ) async {
    String? submittedEmail;
    String? submittedPassword;
    Map<String, dynamic>? submittedMetadata;

    await tester.pumpWidget(
      MaterialApp(
        home: AuthPage(
          signUp: ({required email, required password, required data}) async {
            submittedEmail = email;
            submittedPassword = password;
            submittedMetadata = data;
            return true;
          },
        ),
      ),
    );

    await tester.tap(find.text('Não tem conta? Criar uma agora'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'E-mail'),
      ' pessoa@example.com ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Senha'),
      'segredo123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();

    expect(submittedEmail, 'pessoa@example.com');
    expect(submittedPassword, 'segredo123');
    expect(submittedMetadata, {onboardingPendingMetadataKey: true});
  });
}
