import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../models/profile.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.profile});

  final Profile profile;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final _repo = WeightRepo();
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await _repo.list();
      if (mounted) {
        setState(() {
          _entries = rows;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addWeight() async {
    final controller = TextEditingController();
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registrar peso'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Peso (kg)',
            suffixText: 'kg',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
                context,
                double.tryParse(controller.text.replaceAll(',', '.'))),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (value != null && value > 20 && value < 400) {
      await _repo.add(DateTime.now(), value);
      _load();
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir registro?'),
        content: Text(
            '${(row['weight_kg'] as num).toStringAsFixed(1)} kg em ${_fmtDay(row['day'] as String)}'),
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
      await _repo.remove(row['id'] as String);
      _load();
    }
  }

  String _fmtDay(String day) =>
      DateFormat('dd/MM/yy').format(DateTime.parse(day));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Progresso')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addWeight,
        icon: const Icon(Icons.monitor_weight_outlined),
        label: const Text('Registrar peso'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_entries.length >= 2) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 24, 8),
                        child: SizedBox(
                          height: 220,
                          child: _WeightChart(
                              entries: _entries, color: scheme.primary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 80),
                      child: Column(
                        children: [
                          Icon(Icons.monitor_weight_outlined,
                              size: 56, color: scheme.outline),
                          const SizedBox(height: 12),
                          const Text(
                            'Nenhuma pesagem ainda.\nRegistre seu peso para acompanhar a evolução!',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (final row in _entries.reversed)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.scale, size: 20),
                              title: Text(
                                  '${(row['weight_kg'] as num).toStringAsFixed(1)} kg'),
                              trailing: Text(_fmtDay(row['day'] as String)),
                              onLongPress: () => _confirmDelete(row),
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

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.entries, required this.color});

  final List<Map<String, dynamic>> entries;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < entries.length; i++) {
      spots.add(FlSpot(
          i.toDouble(), (entries[i]['weight_kg'] as num).toDouble()));
    }
    final weights = spots.map((s) => s.y).toList();
    final minW = weights.reduce((a, b) => a < b ? a : b);
    final maxW = weights.reduce((a, b) => a > b ? a : b);
    final pad = ((maxW - minW) * 0.2).clamp(1.0, 10.0);

    String label(int i) {
      if (i < 0 || i >= entries.length) return '';
      return DateFormat('dd/MM')
          .format(DateTime.parse(entries[i]['day'] as String));
    }

    return LineChart(
      LineChartData(
        minY: minW - pad,
        maxY: maxW + pad,
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 44),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: (entries.length / 4).ceilToDouble().clamp(1, 1000),
              getTitlesWidget: (value, meta) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(label(value.round()),
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            barWidth: 3,
            color: color,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}
