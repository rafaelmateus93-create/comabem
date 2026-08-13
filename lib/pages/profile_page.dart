import 'package:flutter/material.dart';

import '../data/db.dart';
import '../models/profile.dart';
import 'onboarding_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage(
      {super.key, required this.profile, required this.onProfileChanged});

  final Profile profile;
  final VoidCallback onProfileChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    profile.name.isEmpty
                        ? '?'
                        : profile.name.characters.first.toUpperCase(),
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(color: scheme.onPrimaryContainer),
                  ),
                ),
                const SizedBox(height: 8),
                Text(profile.name,
                    style: Theme.of(context).textTheme.titleLarge),
                Text(
                  '${Profile.goalLabels[profile.goal] ?? profile.goal} · ${profile.weightKg.toStringAsFixed(1)} kg · ${profile.heightCm.round()} cm',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Metas diárias',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _TargetRow(
                      label: '💪 Proteína',
                      value: '${profile.proteinTarget} g',
                      emphasized: true),
                  _TargetRow(label: 'Calorias', value: '${profile.kcalTarget} kcal'),
                  _TargetRow(label: 'Carboidrato', value: '${profile.carbsTarget} g'),
                  _TargetRow(label: 'Gordura', value: '${profile.fatTarget} g'),
                  _TargetRow(label: 'Água', value: '${profile.waterTargetMl} ml'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar perfil e metas'),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => OnboardingPage(
                    existing: profile,
                    onSaved: onProfileChanged,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Sair da conta'),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Sair da conta?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Sair')),
                  ],
                ),
              );
              if (ok == true) await supa.auth.signOut();
            },
          ),
          const SizedBox(height: 24),
          Text(
            'ComaBEM v0.1.0\nValores nutricionais aproximados (base Tabela TACO).',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    const proteinColor = Color(0xFFD32F2F);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: emphasized
                  ? const TextStyle(
                      fontWeight: FontWeight.bold, color: proteinColor)
                  : null,
            ),
          ),
          Text(
            value,
            style: emphasized
                ? const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: proteinColor)
                : const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
