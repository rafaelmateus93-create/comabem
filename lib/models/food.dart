/// Alimento do banco local (valores por 100 g/ml).
class Food {
  final String id;
  final String name;
  final String group;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final String unit; // 'g' ou 'ml'
  final String portionLabel;
  final double portionGrams;

  const Food({
    required this.id,
    required this.name,
    required this.group,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.unit,
    required this.portionLabel,
    required this.portionGrams,
  });

  factory Food.fromMap(Map<String, dynamic> m) => Food(
        id: m['id'] as String,
        name: m['name'] as String,
        group: m['group'] as String,
        kcal: (m['kcal'] as num).toDouble(),
        protein: (m['protein'] as num).toDouble(),
        carbs: (m['carbs'] as num).toDouble(),
        fat: (m['fat'] as num).toDouble(),
        unit: m['unit'] as String? ?? 'g',
        portionLabel: m['portionLabel'] as String? ?? 'porção',
        portionGrams: (m['portionGrams'] as num?)?.toDouble() ?? 100,
      );
}
