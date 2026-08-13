/// Perfil do usuário com dados corporais e metas nutricionais.
class Profile {
  final String id;
  String name;
  String sex; // 'M' ou 'F'
  int age;
  double heightCm;
  double weightKg;
  String activity; // sedentario | leve | moderado | intenso | atleta
  String goal; // cutting | manter | bulking
  int kcalTarget;
  int proteinTarget;
  int carbsTarget;
  int fatTarget;
  int waterTargetMl;

  Profile({
    required this.id,
    required this.name,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.goal,
    required this.kcalTarget,
    required this.proteinTarget,
    required this.carbsTarget,
    required this.fatTarget,
    required this.waterTargetMl,
  });

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        sex: m['sex'] as String? ?? 'M',
        age: (m['age'] as num?)?.toInt() ?? 25,
        heightCm: (m['height_cm'] as num?)?.toDouble() ?? 170,
        weightKg: (m['weight_kg'] as num?)?.toDouble() ?? 70,
        activity: m['activity'] as String? ?? 'moderado',
        goal: m['goal'] as String? ?? 'manter',
        kcalTarget: (m['kcal_target'] as num?)?.toInt() ?? 2000,
        proteinTarget: (m['protein_target'] as num?)?.toInt() ?? 130,
        carbsTarget: (m['carbs_target'] as num?)?.toInt() ?? 220,
        fatTarget: (m['fat_target'] as num?)?.toInt() ?? 60,
        waterTargetMl: (m['water_target_ml'] as num?)?.toInt() ?? 2500,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'sex': sex,
        'age': age,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'activity': activity,
        'goal': goal,
        'kcal_target': kcalTarget,
        'protein_target': proteinTarget,
        'carbs_target': carbsTarget,
        'fat_target': fatTarget,
        'water_target_ml': waterTargetMl,
      };

  static const activityLabels = {
    'sedentario': 'Sedentário (pouco ou nenhum exercício)',
    'leve': 'Leve (1–3x por semana)',
    'moderado': 'Moderado (3–5x por semana)',
    'intenso': 'Intenso (6–7x por semana)',
    'atleta': 'Muito intenso (2x ao dia)',
  };

  static const goalLabels = {
    'cutting': 'Perder gordura',
    'manter': 'Manter peso',
    'bulking': 'Ganhar massa',
  };
}

/// Metas calculadas a partir dos dados corporais.
class Targets {
  final int kcal;
  final int protein;
  final int carbs;
  final int fat;
  final int waterMl;

  const Targets(this.kcal, this.protein, this.carbs, this.fat, this.waterMl);

  /// TMB por Mifflin-St Jeor, TDEE por fator de atividade e ajuste por objetivo.
  static Targets calculate({
    required String sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required String activity,
    required String goal,
  }) {
    final bmr = sex == 'M'
        ? 10 * weightKg + 6.25 * heightCm - 5 * age + 5
        : 10 * weightKg + 6.25 * heightCm - 5 * age - 161;

    const factors = {
      'sedentario': 1.2,
      'leve': 1.375,
      'moderado': 1.55,
      'intenso': 1.725,
      'atleta': 1.9,
    };
    final tdee = bmr * (factors[activity] ?? 1.55);

    const goalAdjust = {'cutting': 0.80, 'manter': 1.0, 'bulking': 1.10};
    final kcal = (tdee * (goalAdjust[goal] ?? 1.0)).round();

    final proteinPerKg = goal == 'cutting' ? 2.0 : 1.8;
    final protein = (weightKg * proteinPerKg).round();
    final fat = (kcal * 0.25 / 9).round();
    final carbs = ((kcal - protein * 4 - fat * 9) / 4).round().clamp(0, 10000);
    final water = ((weightKg * 35) / 50).round() * 50;

    return Targets(kcal, protein, carbs, fat, water);
  }
}
