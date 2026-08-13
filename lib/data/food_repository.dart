import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/food.dart';

/// Banco de alimentos local (assets/foods.json), com busca sem acentos.
class FoodRepository {
  static final FoodRepository instance = FoodRepository._();
  FoodRepository._();

  List<Food>? _foods;

  Future<List<Food>> _load() async {
    if (_foods != null) return _foods!;
    final raw = await rootBundle.loadString('assets/foods.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _foods = (data['foods'] as List)
        .map((e) => Food.fromMap(e as Map<String, dynamic>))
        .toList();
    return _foods!;
  }

  static String normalize(String s) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final lower = s.toLowerCase();
    final buf = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      final idx = from.indexOf(ch);
      buf.write(idx >= 0 ? to[idx] : ch);
    }
    return buf.toString();
  }

  /// Busca por termos: todos os termos da consulta precisam aparecer no nome.
  Future<List<Food>> search(String query) async {
    final foods = await _load();
    final q = normalize(query.trim());
    if (q.isEmpty) return foods.take(30).toList();

    final terms = q.split(RegExp(r'\s+'));
    final scored = <(Food, int)>[];
    for (final f in foods) {
      final name = normalize(f.name);
      if (terms.every(name.contains)) {
        // Nomes que começam pelo termo vêm primeiro.
        final score = name.startsWith(terms.first) ? 0 : 1;
        scored.add((f, score));
      }
    }
    scored.sort((a, b) {
      final c = a.$2.compareTo(b.$2);
      return c != 0 ? c : a.$1.name.compareTo(b.$1.name);
    });
    return scored.map((e) => e.$1).take(50).toList();
  }
}
