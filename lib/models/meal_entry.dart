import 'package:intl/intl.dart';

const mealTypes = ['cafe', 'almoco', 'lanche', 'jantar', 'pre_treino', 'extra'];

const mealTypeLabels = {
  'cafe': 'Café da manhã',
  'almoco': 'Almoço',
  'lanche': 'Lanches',
  'jantar': 'Jantar',
  'pre_treino': 'Pré-treino',
  'extra': 'Extras / fora da dieta',
};

String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Um item registrado no diário alimentar.
class MealEntry {
  final String? id;
  final String userId;
  final String day; // yyyy-MM-dd
  final String mealType;
  final String foodName;
  final String source; // taco | custom | ai
  final double quantityG;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const MealEntry({
    this.id,
    required this.userId,
    required this.day,
    required this.mealType,
    required this.foodName,
    required this.source,
    required this.quantityG,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  factory MealEntry.fromMap(Map<String, dynamic> m) => MealEntry(
        id: m['id'] as String?,
        userId: m['user_id'] as String,
        day: m['day'] as String,
        mealType: m['meal_type'] as String,
        foodName: m['food_name'] as String,
        source: m['source'] as String? ?? 'taco',
        quantityG: (m['quantity_g'] as num).toDouble(),
        kcal: (m['kcal'] as num).toDouble(),
        proteinG: (m['protein_g'] as num).toDouble(),
        carbsG: (m['carbs_g'] as num).toDouble(),
        fatG: (m['fat_g'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'day': day,
        'meal_type': mealType,
        'food_name': foodName,
        'source': source,
        'quantity_g': quantityG,
        'kcal': kcal,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
      };
}
