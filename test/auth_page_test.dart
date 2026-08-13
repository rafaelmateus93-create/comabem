import 'package:comabem/pages/auth_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exibe a logo aprovada na tela de login', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    expect(find.bySemanticsLabel('Logo ComaBEM'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/branding/comabem_logo.png',
    );
    expect(find.text('ComaBEM'), findsOneWidget);
  });
}
