import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/db.dart';
import '../data/food_repository.dart';
import '../models/food.dart';
import '../models/meal_entry.dart';

/// Busca de alimentos e registro no diário.
class FoodSearchPage extends StatefulWidget {
  const FoodSearchPage({super.key, required this.day, required this.mealType});

  final DateTime day;
  final String mealType;

  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<FoodSearchPage> {
  final _controller = TextEditingController();
  List<Food> _results = [];
  bool _added = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    final results = await FoodRepository.instance.search(q);
    if (mounted) setState(() => _results = results);
  }

  Future<void> _pickFood(Food food) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _QuantitySheet(
        food: food,
        day: widget.day,
        mealType: widget.mealType,
      ),
    );
    if (!mounted) return;
    if (result == true) {
      _added = true;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${food.name} adicionado!'),
        duration: const Duration(seconds: 1),
      ));
    } else if (result is (String, double)) {
      // Usuário pediu para ajustar os valores manualmente:
      // abre o formulário manual pré-preenchido com a estimativa.
      final grams = result.$2;
      final factor = grams / 100;
      final added = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _CustomFoodSheet(
          day: widget.day,
          mealType: widget.mealType,
          initialName: food.name,
          initialGrams: grams,
          initialKcal: food.kcal * factor,
          initialProtein: food.protein * factor,
          initialCarbs: food.carbs * factor,
          initialFat: food.fat * factor,
        ),
      );
      if (added == true && mounted) {
        _added = true;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Alimento adicionado com valores ajustados!'),
          duration: Duration(seconds: 1),
        ));
      }
    }
  }

  Future<void> _addCustom() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CustomFoodSheet(day: widget.day, mealType: widget.mealType),
    );
    if (added == true && mounted) {
      _added = true;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Alimento adicionado!'),
        duration: Duration(seconds: 1),
      ));
    }
  }

  Future<void> _askAi() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AiFoodSheet(
        day: widget.day,
        mealType: widget.mealType,
        initialText: _controller.text.trim(),
      ),
    );
    if (added == true && mounted) {
      _added = true;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Refeição adicionada pela IA!'),
        duration: Duration(seconds: 1),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.of(context).pop(_added);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Adicionar — ${mealTypeLabels[widget.mealType]}'),
          actions: [
            IconButton(
              tooltip: 'Alimento manual',
              icon: const Icon(Icons.edit_note),
              onPressed: _addCustom,
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _search,
                decoration: InputDecoration(
                  hintText: 'Buscar alimento (ex: arroz, frango...)',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _controller.clear();
                            _search('');
                          },
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _askAi,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.auto_awesome,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Calcular com IA',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                              Text(
                                'Descreva o que comeu, ex: "200 g de frango cozido com cenoura"',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Nenhum alimento encontrado.'),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _askAi,
                            icon: const Icon(Icons.auto_awesome),
                            label: const Text('Calcular com IA'),
                          ),
                          const SizedBox(height: 4),
                          OutlinedButton.icon(
                            onPressed: _addCustom,
                            icon: const Icon(Icons.edit_note),
                            label: const Text('Adicionar manualmente'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, i) {
                        final f = _results[i];
                        return ListTile(
                          title: Text(f.name),
                          subtitle: Text(
                              '${f.group} · ${f.kcal.round()} kcal / 100 ${f.unit}'),
                          trailing: const Icon(Icons.add_circle_outline),
                          onTap: () => _pickFood(f),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sheet para escolher a quantidade e confirmar.
class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({
    required this.food,
    required this.day,
    required this.mealType,
  });

  final Food food;
  final DateTime day;
  final String mealType;

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  late final TextEditingController _qty;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _qty = TextEditingController(
        text: widget.food.portionGrams.round().toString());
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  double get _grams =>
      double.tryParse(_qty.text.replaceAll(',', '.')) ?? 0;

  Future<void> _confirm() async {
    if (_grams <= 0) return;
    setState(() => _busy = true);
    final f = widget.food;
    final factor = _grams / 100;
    try {
      await DiaryRepo().add(MealEntry(
        userId: currentUserId,
        day: dayKey(widget.day),
        mealType: widget.mealType,
        foodName: f.name,
        source: 'taco',
        quantityG: _grams,
        kcal: f.kcal * factor,
        proteinG: f.protein * factor,
        carbsG: f.carbs * factor,
        fatG: f.fat * factor,
      ));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final factor = _grams / 100;
    final unit = f.unit;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(f.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('${f.kcal.round()} kcal / 100 $unit',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(
            controller: _qty,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Quantidade ($unit)',
              suffixText: unit,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: Text(
                    '${f.portionLabel} (${f.portionGrams.round()} $unit)'),
                onPressed: () {
                  _qty.text = f.portionGrams.round().toString();
                  setState(() {});
                },
              ),
              for (final g in [50, 100, 150, 200])
                ActionChip(
                  label: Text('$g $unit'),
                  onPressed: () {
                    _qty.text = g.toString();
                    setState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MacroPreview(label: 'kcal', value: f.kcal * factor),
              _MacroPreview(label: 'Prot.', value: f.protein * factor),
              _MacroPreview(label: 'Carb.', value: f.carbs * factor),
              _MacroPreview(label: 'Gord.', value: f.fat * factor),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy || _grams <= 0 ? null : _confirm,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Adicionar ao diário'),
          ),
          TextButton(
            onPressed: _grams <= 0
                ? null
                : () => Navigator.of(context).pop(('manual', _grams)),
            child: const Text('Ajustar valores manualmente (ex: rótulo ou dieta)'),
          ),
        ],
      ),
    );
  }
}

class _MacroPreview extends StatelessWidget {
  const _MacroPreview({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value.round().toString(),
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Consulta à IA: descreve a refeição em texto livre e recebe os macros.
class _AiFoodSheet extends StatefulWidget {
  const _AiFoodSheet({
    required this.day,
    required this.mealType,
    this.initialText = '',
  });

  final DateTime day;
  final String mealType;
  final String initialText;

  @override
  State<_AiFoodSheet> createState() => _AiFoodSheetState();
}

class _AiFoodSheetState extends State<_AiFoodSheet> {
  late final TextEditingController _description =
      TextEditingController(text: widget.initialText);
  AiEstimate? _estimate;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _estimateNow() async {
    final text = _description.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
      _estimate = null;
    });
    try {
      final estimate = await AiRepo().estimateFood(text);
      if (!mounted) return;
      setState(() {
        _estimate = estimate;
        _loading = false;
        if (estimate.items.isEmpty) {
          _error = estimate.notes.isNotEmpty
              ? estimate.notes
              : 'Não identifiquei alimentos nessa descrição.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() {
        _loading = false;
        _error = msg.contains('IA')
            // Erros de configuração/créditos vêm com mensagem própria da função.
            ? msg.replaceFirst('Exception: ', '')
            : 'Não consegui calcular agora. Verifique sua conexão e tente de novo.';
      });
    }
  }

  Future<void> _addAll() async {
    final estimate = _estimate;
    if (estimate == null || estimate.items.isEmpty) return;
    setState(() => _saving = true);
    try {
      final repo = DiaryRepo();
      for (final item in estimate.items) {
        await repo.add(MealEntry(
          userId: currentUserId,
          day: dayKey(widget.day),
          mealType: widget.mealType,
          foodName: item.name,
          source: 'ai',
          quantityG: item.quantityG,
          kcal: item.kcal,
          proteinG: item.proteinG,
          carbsG: item.carbsG,
          fatG: item.fatG,
        ));
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estimate = _estimate;
    final totalProtein =
        estimate?.items.fold<double>(0, (s, i) => s + i.proteinG) ?? 0;
    final totalKcal =
        estimate?.items.fold<double>(0, (s, i) => s + i.kcal) ?? 0;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text('Calcular com IA',
                  style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Descreva o que comeu, com quantidades se souber.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            maxLength: 600,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ex: 200 g de peito de frango cozido com cenoura',
            ),
          ),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: _loading ? null : _estimateNow,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.calculate_outlined),
            label: Text(_loading ? 'Calculando...' : 'Calcular macros'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (estimate != null && estimate.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in estimate.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text(
                                    '${item.kcal.round()} kcal · C ${item.carbsG.round()} · G ${item.fatG.round()}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${item.proteinG.round()} g',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: kProteinColor,
                              ),
                            ),
                            Text(' prot.',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        Text(
                          '${totalProtein.round()} g proteína · ${totalKcal.round()} kcal',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: kProteinColor),
                        ),
                      ],
                    ),
                    if (estimate.notes.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          estimate.notes,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _addAll,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Adicionar tudo ao diário'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Registro manual: nome + macros digitados direto.
/// Pode vir pré-preenchido quando o usuário pede para ajustar
/// os valores de um alimento da lista.
class _CustomFoodSheet extends StatefulWidget {
  const _CustomFoodSheet({
    required this.day,
    required this.mealType,
    this.initialName,
    this.initialGrams,
    this.initialKcal,
    this.initialProtein,
    this.initialCarbs,
    this.initialFat,
  });

  final DateTime day;
  final String mealType;
  final String? initialName;
  final double? initialGrams;
  final double? initialKcal;
  final double? initialProtein;
  final double? initialCarbs;
  final double? initialFat;

  @override
  State<_CustomFoodSheet> createState() => _CustomFoodSheetState();
}

class _CustomFoodSheetState extends State<_CustomFoodSheet> {
  late final _name = TextEditingController(text: widget.initialName ?? '');
  late final _kcal = TextEditingController(
      text: widget.initialKcal?.round().toString() ?? '');
  late final _protein = TextEditingController(
      text: widget.initialProtein?.round().toString() ?? '0');
  late final _carbs = TextEditingController(
      text: widget.initialCarbs?.round().toString() ?? '0');
  late final _fat = TextEditingController(
      text: widget.initialFat?.round().toString() ?? '0');
  late final _grams = TextEditingController(
      text: widget.initialGrams?.round().toString() ?? '100');
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _kcal, _protein, _carbs, _fat, _grams]) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? 0;

  Future<void> _confirm() async {
    if (_name.text.trim().isEmpty || _num(_kcal) <= 0) return;
    setState(() => _busy = true);
    try {
      await DiaryRepo().add(MealEntry(
        userId: currentUserId,
        day: dayKey(widget.day),
        mealType: widget.mealType,
        foodName: _name.text.trim(),
        source: 'custom',
        quantityG: _num(_grams),
        kcal: _num(_kcal),
        proteinG: _num(_protein),
        carbsG: _num(_carbs),
        fatG: _num(_fat),
      ));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Alimento manual',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Informe os valores totais da porção que você comeu.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nome do alimento'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _grams,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Quantidade (g)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _kcal,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Calorias'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _protein,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Proteína (g)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _carbs,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Carb. (g)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _fat,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Gord. (g)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                _busy || _name.text.trim().isEmpty ? null : _confirm,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Adicionar ao diário'),
          ),
        ],
      ),
    );
  }
}
