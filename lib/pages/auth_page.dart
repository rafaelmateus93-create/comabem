import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_onboarding.dart';
import '../data/db.dart';

typedef SignUpOperation =
    Future<bool> Function({
      required String email,
      required String password,
      required Map<String, dynamic> data,
    });

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.signUp});

  final SignUpOperation? signUp;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isLogin = true;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_isLogin) {
        await supa.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        final signUp = widget.signUp ?? _signUp;
        final hasSession = await signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: const {onboardingPendingMetadataKey: true},
        );
        if (!hasSession && mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Conta criada! Confirme seu e-mail antes de entrar (verifique a caixa de entrada).',
              ),
            ),
          );
        }
      }
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_friendlyError(e))));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erro de conexão. Tente novamente. ($e)')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _signUp({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  }) async {
    final response = await supa.auth.signUp(
      email: email,
      password: password,
      data: data,
    );
    return response.session != null;
  }

  String _friendlyError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (msg.contains('already registered')) {
      return 'Este e-mail já tem uma conta. Use "Entrar".';
    }
    if (msg.contains('email not confirmed')) {
      return 'E-mail ainda não confirmado. Verifique sua caixa de entrada.';
    }
    if (msg.contains('at least 6')) {
      return 'A senha precisa ter pelo menos 6 caracteres.';
    }
    return 'Erro: ${e.message}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/branding/comabem_logo.png',
                    width: 88,
                    height: 88,
                    semanticLabel: 'Logo ComaBEM',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ComaBEM',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    'Seu diário de refeições e macros',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'E-mail',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Informe um e-mail válido'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => v == null || v.length < 6
                        ? 'Mínimo de 6 caracteres'
                        : null,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isLogin ? 'Entrar' : 'Criar conta'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _isLogin = !_isLogin),
                    child: Text(
                      _isLogin
                          ? 'Não tem conta? Criar uma agora'
                          : 'Já tem conta? Entrar',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
