import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/meal_entry.dart';
import '../models/profile.dart';

SupabaseClient get supa => Supabase.instance.client;

String get currentUserId => supa.auth.currentUser!.id;

class ProfileRepo {
  Future<Profile?> fetch() async {
    final data = await supa
        .from('profiles')
        .select()
        .eq('id', currentUserId)
        .maybeSingle();
    return data == null ? null : Profile.fromMap(data);
  }

  Future<void> save(Profile p) async {
    await supa.from('profiles').upsert(p.toMap());
  }
}

class DiaryRepo {
  Future<List<MealEntry>> entriesFor(DateTime day) async {
    final rows = await supa
        .from('meal_entries')
        .select()
        .eq('user_id', currentUserId)
        .eq('day', dayKey(day))
        .order('created_at', ascending: true);
    return rows.map(MealEntry.fromMap).toList();
  }

  Future<void> add(MealEntry e) async {
    await supa.from('meal_entries').insert(e.toMap());
  }

  Future<void> remove(String id) async {
    await supa.from('meal_entries').delete().eq('id', id);
  }

  Future<void> updateEntry(String id, Map<String, dynamic> fields) async {
    await supa.from('meal_entries').update(fields).eq('id', id);
  }

  Future<int> waterFor(DateTime day) async {
    final row = await supa
        .from('water_days')
        .select()
        .eq('user_id', currentUserId)
        .eq('day', dayKey(day))
        .maybeSingle();
    return (row?['ml'] as num?)?.toInt() ?? 0;
  }

  /// Incrementa a água do dia de forma atômica no servidor
  /// e devolve o total atualizado.
  Future<int> addWater(DateTime day, int delta) async {
    final res = await supa.rpc('add_water', params: {
      'p_day': dayKey(day),
      'p_delta': delta,
    });
    return (res as num).toInt();
  }
}

/// Item estimado pela IA (Edge Function estimate-food).
class AiFoodItem {
  final String name;
  final double quantityG;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const AiFoodItem({
    required this.name,
    required this.quantityG,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  factory AiFoodItem.fromMap(Map<String, dynamic> m) => AiFoodItem(
        name: m['name'] as String,
        quantityG: (m['quantity_g'] as num).toDouble(),
        kcal: (m['kcal'] as num).toDouble(),
        proteinG: (m['protein_g'] as num).toDouble(),
        carbsG: (m['carbs_g'] as num).toDouble(),
        fatG: (m['fat_g'] as num).toDouble(),
      );
}

class AiEstimate {
  final List<AiFoodItem> items;
  final String notes;

  const AiEstimate({required this.items, required this.notes});
}

class AiRepo {
  Future<AiEstimate> estimateFood(String description) async {
    late final Map<String, dynamic> data;
    try {
      final res = await supa.functions.invoke(
        'estimate-food',
        body: {'description': description},
      );
      data = Map<String, dynamic>.from(res.data as Map);
    } on FunctionException catch (e) {
      // A função sinaliza erros de configuração/créditos com status != 2xx;
      // repassamos a mensagem dela para a tela.
      final details = e.details;
      final msg = details is Map ? details['error'] as String? : null;
      throw Exception(msg ?? 'Falha ao consultar a IA.');
    }
    if (data['error'] != null) {
      throw Exception(data['error']);
    }
    final items = (data['items'] as List)
        .map((e) => AiFoodItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    return AiEstimate(items: items, notes: data['notes'] as String? ?? '');
  }
}

class WeightRepo {
  Future<List<Map<String, dynamic>>> list() async {
    final rows = await supa
        .from('weight_entries')
        .select()
        .eq('user_id', currentUserId)
        .order('day', ascending: true);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> add(DateTime day, double weightKg) async {
    await supa.from('weight_entries').insert({
      'user_id': currentUserId,
      'day': dayKey(day),
      'weight_kg': weightKg,
    });
  }

  Future<void> remove(String id) async {
    await supa.from('weight_entries').delete().eq('id', id);
  }
}
