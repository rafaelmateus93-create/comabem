import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../data/db.dart';
import '../models/meal_entry.dart';
import '../models/profile.dart';
import 'food_search_page.dart';

/// Detalhe de uma refeição: totais em destaque, edição de quantidade
/// e exclusão por item.
class MealDetailPage extends StatefulWidget {
  const MealDetailPage({
    super.key,
    required this.day,
    required this.mealType,
    required this.profile,
  });

  final DateTime day;
  final String mealType;
  final Profile profile;

  @override
  State<MealDetailPage> createState() => _MealDetailPageState();
}

class _MealDetailPageState extends State<MealDetailPage> {
  final _repo = DiaryRepo();
  List<MealEntry> _entries = [];
  bool _loading = true;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final all = await _repo.entriesFor(widget.day);
      if (!mounted) return;
      setState(() {
        _entries = all.where((e) => e.mealType == widget.mealType).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao carregar: $e')));
    }
  }

  Future<void> _add() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            FoodSearchPage(day: widget.day, mealType: widget.mealType),
      ),
    );
    if (added == true) {
      _changed = true;
      _load();
    }
  }

  Future<void> _delete(MealEntry e) async {
    if (e.id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir item?'),
        content: Text(e.foodName),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Excluir')),
        ],
      ),
    );
    if (ok == true) {
      await _repo.remove(e.id!);
      _changed = true;
      _load();
    }
  }

  /// Edita a quantidade: os macros são reescalados proporcionalmente.
  Future<void> _editQuantity(MealEntry e) async {
    if (e.id == null || e.quantityG <= 0) return;
    final controller =
        TextEditingController(text: e.quantityG.round().toString());
    final newQty = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(e.foodName),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Nova quantidade',
            suffixText: 'g/ml',
            helperText: 'Os nutrientes são recalculados na proporção.',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(
                context, double.tryParse(controller.text.replaceAll(',', '.'))),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (newQty == null || newQty <= 0) return;
    final factor = newQty / e.quantityG;
    await _repo.updateEntry(e.id!, {
      'quantity_g': newQty,
      'kcal': e.kcal * factor,
      'protein_g': e.proteinG * factor,
      'carbs_g': e.carbsG * factor,
      'fat_g': e.fatG * factor,
    });
    _changed = true;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final protein = _entries.fold<double>(0, (s, e) => s + e.proteinG);
    final kcal = _entries.fold<double>(0, (s, e) => s + e.kcal);
    final carbs = _entries.fold<double>(0, (s, e) => s + e.carbsG);
    final fat = _entries.fold<double>(0, (s, e) => s + e.fatG);
    final dayLabel = DateFormat("d 'de' MMMM", 'pt_BR').format(widget.day);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('${mealTypeLabels[widget.mealType]} · $dayLabel'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Adicionar'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                protein.round().toString(),
                                style: Theme.of(context)
                                    .textTheme
                                    .displaySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: kProteinColor,
                                    ),
                              ),
                              const Padding(
                                padding: EdgeInsets.only(bottom: 6, left: 4),
                                child: Text('g de proteína',
                                    style: TextStyle(
                                        color: kProteinColor,
                                        fontWeight: FontWeight.w600)),
                              ),
                              const Spacer(),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text('${kcal.round()} kcal',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Text('Carboidrato: ${carbs.round()} g',
                                  style: const TextStyle(color: kCarbsColor)),
                              Text('Gordura: ${fat.round()} g',
                                  style: const TextStyle(color: kFatColor)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_entries.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Text(
                        'Nada registrado nesta refeição ainda.\nToque em "Adicionar".',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (final e in _entries)
                            ListTile(
                              title: Text(e.foodName),
                              subtitle: Text(
                                  '${e.quantityG.round()} g · ${e.kcal.round()} kcal · C ${e.carbsG.round()} · G ${e.fatG.round()}'),
                              leading: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${e.proteinG.round()}g',
                                    style: const TextStyle(
                                      color: kProteinColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text('prot.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Editar quantidade',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _editQuantity(e),
                                  ),
                                  IconButton(
                                    tooltip: 'Excluir',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _delete(e),
                                  ),
                                ],
                              ),
                              onTap: () => _editQuantity(e),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 80),
                ],
              ),
      ),
    );
  }
}
