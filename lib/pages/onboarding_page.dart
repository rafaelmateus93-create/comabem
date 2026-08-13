import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_onboarding.dart';
import '../data/db.dart';
import '../models/profile.dart';

typedef ProfileSaver = Future<void> Function(Profile profile);
typedef OnboardingPendingClearer = Future<void> Function();
typedef CurrentUserIdReader = String Function();

/// Cadastro/edição do perfil: dados corporais + metas calculadas e editáveis.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    this.existing,
    required this.onSaved,
    this.saveProfile,
    this.clearOnboardingPending,
    this.currentUserId,
  });

  final Profile? existing;
  final VoidCallback onSaved;
  final ProfileSaver? saveProfile;
  final OnboardingPendingClearer? clearOnboardingPending;
  final CurrentUserIdReader? currentUserId;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _kcal;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fat;
  late final TextEditingController _water;

  String _sex = 'M';
  String _activity = 'moderado';
  String _goal = 'manter';
  bool _busy = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _name = TextEditingController(text: p?.name ?? '');
    _age = TextEditingController(text: p?.age.toString() ?? '');
    _height = TextEditingController(text: p?.heightCm.toStringAsFixed(0) ?? '');
    _weight = TextEditingController(text: p?.weightKg.toStringAsFixed(1) ?? '');
    _kcal = TextEditingController(text: p?.kcalTarget.toString() ?? '');
    _protein = TextEditingController(text: p?.proteinTarget.toString() ?? '');
    _carbs = TextEditingController(text: p?.carbsTarget.toString() ?? '');
    _fat = TextEditingController(text: p?.fatTarget.toString() ?? '');
    _water = TextEditingController(text: p?.waterTargetMl.toString() ?? '');
    _sex = p?.sex ?? 'M';
    _activity = p?.activity ?? 'moderado';
    _goal = p?.goal ?? 'manter';
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _age,
      _height,
      _weight,
      _kcal,
      _protein,
      _carbs,
      _fat,
      _water,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _recalculate() {
    final age = int.tryParse(_age.text);
    final height = double.tryParse(_height.text.replaceAll(',', '.'));
    final weight = double.tryParse(_weight.text.replaceAll(',', '.'));
    if (age == null || height == null || weight == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha idade, altura e peso para calcular.'),
        ),
      );
      return;
    }
    final t = Targets.calculate(
      sex: _sex,
      age: age,
      heightCm: height,
      weightKg: weight,
      activity: _activity,
      goal: _goal,
    );
    setState(() {
      _kcal.text = t.kcal.toString();
      _protein.text = t.protein.toString();
      _carbs.text = t.carbs.toString();
      _fat.text = t.fat.toString();
      _water.text = t.waterMl.toString();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_kcal.text.isEmpty) {
      _recalculate();
      if (_kcal.text.isEmpty) return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final profile = Profile(
        id: widget.currentUserId?.call() ?? currentUserId,
        name: _name.text.trim(),
        sex: _sex,
        age: int.parse(_age.text),
        heightCm: double.parse(_height.text.replaceAll(',', '.')),
        weightKg: double.parse(_weight.text.replaceAll(',', '.')),
        activity: _activity,
        goal: _goal,
        kcalTarget: int.parse(_kcal.text),
        proteinTarget: int.parse(_protein.text),
        carbsTarget: int.parse(_carbs.text),
        fatTarget: int.parse(_fat.text),
        waterTargetMl: int.parse(_water.text),
      );
      final saveProfile = widget.saveProfile ?? ProfileRepo().save;
      await saveProfile(profile);
      if (!_isEditing) {
        final clearOnboardingPending =
            widget.clearOnboardingPending ?? _clearOnboardingPending;
        await clearOnboardingPending();
      }
      if (mounted) {
        if (_isEditing) Navigator.of(context).pop();
        widget.onSaved();
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearOnboardingPending() async {
    await supa.auth.updateUser(
      UserAttributes(data: const {onboardingPendingMetadataKey: false}),
    );
  }

  String? _requiredNumber(String? v) {
    if (v == null || v.trim().isEmpty) return 'Obrigatório';
    if (double.tryParse(v.replaceAll(',', '.')) == null) {
      return 'Número inválido';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar perfil e metas' : 'Vamos começar!'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!_isEditing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Conte um pouco sobre você para calcularmos suas metas diárias de calorias e macros.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Seu nome'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'M', label: Text('Masculino')),
                  ButtonSegment(value: 'F', label: Text('Feminino')),
                ],
                selected: {_sex},
                onSelectionChanged: (s) => setState(() => _sex = s.first),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _age,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Idade'),
                      validator: _requiredNumber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _height,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Altura (cm)',
                      ),
                      validator: _requiredNumber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Peso (kg)'),
                      validator: _requiredNumber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _activity,
                decoration: const InputDecoration(
                  labelText: 'Nível de atividade',
                ),
                items: Profile.activityLabels.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _activity = v!),
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: Profile.goalLabels.entries
                    .map(
                      (e) => ButtonSegment(value: e.key, label: Text(e.value)),
                    )
                    .toList(),
                selected: {_goal},
                onSelectionChanged: (s) => setState(() => _goal = s.first),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Metas diárias',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _recalculate,
                            icon: const Icon(Icons.calculate_outlined),
                            label: const Text('Calcular'),
                          ),
                        ],
                      ),
                      Text(
                        'Tem dieta de nutricionista? Insira os valores dela aqui. '
                        'Se não tiver, toque em "Calcular" que estimamos por você '
                        '(fórmula Mifflin-St Jeor). Tudo pode ser ajustado depois.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _protein,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Proteína (g) — a meta mais importante',
                          prefixIcon: Icon(
                            Icons.fitness_center,
                            color: Color(0xFFD32F2F),
                          ),
                        ),
                        validator: _requiredNumber,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _kcal,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Calorias (kcal)',
                              ),
                              validator: _requiredNumber,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _water,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Água (ml)',
                              ),
                              validator: _requiredNumber,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _carbs,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Carboidrato (g)',
                              ),
                              validator: _requiredNumber,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _fat,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Gordura (g)',
                              ),
                              validator: _requiredNumber,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Salvar alterações' : 'Começar a usar'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
