import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/db.dart';
import '../models/meal_entry.dart';
import '../models/profile.dart';
import 'food_search_page.dart';
import 'meal_detail_page.dart';

class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key, required this.profile});

  final Profile profile;

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  final _repo = DiaryRepo();
  DateTime _day = DateTime.now();
  List<MealEntry> _entries = [];
  int _waterMl = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await _repo.entriesFor(_day);
      final water = await _repo.waterFor(_day);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _waterMl = water;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _changeDay(int delta) {
    setState(() => _day = _day.add(Duration(days: delta)));
    _load();
  }

  bool get _isToday => dayKey(_day) == dayKey(DateTime.now());

  Future<void> _addFood(String mealType) async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FoodSearchPage(day: _day, mealType: mealType),
      ),
    );
    if (added == true) _load();
  }

  Future<void> _openMeal(String mealType) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MealDetailPage(
          day: _day,
          mealType: mealType,
          profile: widget.profile,
        ),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _deleteEntry(MealEntry e) async {
    if (e.id == null) return;
    await _repo.remove(e.id!);
    _load();
  }

  Future<void> _addWater(int delta) async {
    final previous = _waterMl;
    setState(() => _waterMl = (_waterMl + delta).clamp(0, 20000));
    try {
      final ml = await _repo.addWater(_day, delta);
      if (mounted) setState(() => _waterMl = ml);
    } catch (e) {
      if (!mounted) return;
      setState(() => _waterMl = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não consegui salvar a água: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isToday
        ? 'Hoje'
        : DateFormat("EEE, d 'de' MMMM", 'pt_BR').format(_day);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _changeDay(-1),
        ),
        actions: [
          if (!_isToday)
            IconButton(
              tooltip: 'Voltar para hoje',
              icon: const Icon(Icons.today),
              onPressed: () {
                setState(() => _day = DateTime.now());
                _load();
              },
            ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _isToday ? null : () => _changeDay(1),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorRetry(error: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _SummaryCard(profile: widget.profile, entries: _entries),
                      const SizedBox(height: 12),
                      for (final type in mealTypes) ...[
                        _MealCard(
                          type: type,
                          entries: _entries
                              .where((e) => e.mealType == type)
                              .toList(),
                          onAdd: () => _addFood(type),
                          onOpen: () => _openMeal(type),
                          onDelete: _deleteEntry,
                        ),
                        const SizedBox(height: 12),
                      ],
                      _WaterCard(
                        current: _waterMl,
                        target: widget.profile.waterTargetMl,
                        onAdd: _addWater,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  const _ErrorRetry({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 40),
            const SizedBox(height: 8),
            Text('Erro ao carregar: $error', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Tentar de novo')),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.profile, required this.entries});

  final Profile profile;
  final List<MealEntry> entries;

  @override
  Widget build(BuildContext context) {
    final kcal = entries.fold<double>(0, (s, e) => s + e.kcal);
    final protein = entries.fold<double>(0, (s, e) => s + e.proteinG);
    final carbs = entries.fold<double>(0, (s, e) => s + e.carbsG);
    final fat = entries.fold<double>(0, (s, e) => s + e.fatG);
    final proteinLeft = profile.proteinTarget - protein;
    final proteinDone = proteinLeft <= 0 && profile.proteinTarget > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.fitness_center, size: 20, color: kProteinColor),
                const SizedBox(width: 6),
                Text(
                  'PROTEÍNA',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: kProteinColor,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  protein.round().toString(),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: kProteinColor,
                      ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6, left: 4),
                  child: Text('/ ${profile.proteinTarget} g',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    proteinDone
                        ? 'Meta batida! 💪'
                        : 'faltam ${proteinLeft.round()} g',
                    style: const TextStyle(
                      color: kProteinColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: profile.proteinTarget == 0
                    ? 0
                    : (protein / profile.proteinTarget).clamp(0.0, 1.0),
                minHeight: 14,
                color: kProteinColor,
                backgroundColor: kProteinColor.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _MacroColumn(
                    label: 'Calorias',
                    value: kcal,
                    target: profile.kcalTarget,
                    unit: 'kcal',
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                _MacroColumn(
                    label: 'Carboidrato',
                    value: carbs,
                    target: profile.carbsTarget,
                    color: kCarbsColor),
                const SizedBox(width: 12),
                _MacroColumn(
                    label: 'Gordura',
                    value: fat,
                    target: profile.fatTarget,
                    color: kFatColor),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  const _MacroColumn({
    required this.label,
    required this.value,
    required this.target,
    required this.color,
    this.unit = 'g',
  });

  final String label;
  final double value;
  final int target;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: target == 0 ? 0 : (value / target).clamp(0.0, 1.0),
              minHeight: 6,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${value.round()} / $target $unit',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.type,
    required this.entries,
    required this.onAdd,
    required this.onOpen,
    required this.onDelete,
  });

  final String type;
  final List<MealEntry> entries;
  final VoidCallback onAdd;
  final VoidCallback onOpen;
  final void Function(MealEntry) onDelete;

  static const icons = {
    'cafe': Icons.free_breakfast_outlined,
    'almoco': Icons.lunch_dining_outlined,
    'lanche': Icons.cookie_outlined,
    'jantar': Icons.dinner_dining_outlined,
    'pre_treino': Icons.bolt_outlined,
    'extra': Icons.fastfood_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final totalKcal = entries.fold<double>(0, (s, e) => s + e.kcal);
    final totalProtein = entries.fold<double>(0, (s, e) => s + e.proteinG);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onOpen,
              child: Row(
                children: [
                  Icon(icons[type], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      mealTypeLabels[type]!,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (entries.isNotEmpty) ...[
                    Text(
                      '${totalProtein.round()} g prot.',
                      style: const TextStyle(
                        color: kProteinColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${totalKcal.round()} kcal',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  IconButton(
                    icon: const Icon(Icons.add_circle),
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: onAdd,
                  ),
                ],
              ),
            ),
            for (final e in entries)
              Dismissible(
                key: ValueKey(e.id ?? e.hashCode),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => onDelete(e),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Icon(Icons.delete,
                      color: Theme.of(context).colorScheme.error),
                ),
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.only(left: 28, right: 8),
                  title: Text(e.foodName),
                  subtitle: Text(
                      '${e.quantityG.round()} g · P ${e.proteinG.round()} · C ${e.carbsG.round()} · G ${e.fatG.round()}'),
                  trailing: Text('${e.kcal.round()} kcal',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  const _WaterCard({
    required this.current,
    required this.target,
    required this.onAdd,
  });

  final int current;
  final int target;
  final void Function(int delta) onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.water_drop, color: Color(0xFF1976D2)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Água',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
                Text('$current / $target ml'),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: target == 0 ? 0 : (current / target).clamp(0.0, 1.0),
                minHeight: 8,
                color: const Color(0xFF1976D2),
                backgroundColor:
                    const Color(0xFF1976D2).withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onAdd(-200),
                    child: const Text('−200'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2)),
                    onPressed: () => onAdd(200),
                    child: const Text('+200 ml'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2)),
                    onPressed: () => onAdd(500),
                    child: const Text('+500 ml'),
                  ),
                ),
              ],
            ),
            if (current >= target && target > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Meta de água batida! 💧',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: scheme.primary, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
