import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/theme.dart';
import 'pages/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
  runApp(const ComaBemApp());
}

/// Mantém o conteúdo com largura de celular e centralizado em telas grandes.
class _CenteredPhoneWidth extends StatelessWidget {
  const _CenteredPhoneWidth({required this.child});

  static const double maxWidth = 520;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= maxWidth) return child;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: ClipRect(child: child),
        ),
      ),
    );
  }
}

class ComaBemApp extends StatelessWidget {
  const ComaBemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ComaBEM',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Na web a janela pode ser muito larga; sem isso os campos esticam
      // de ponta a ponta e o app fica ilegível no computador.
      builder: (context, child) => _CenteredPhoneWidth(child: child!),
      home: const AuthGate(),
    );
  }
}
