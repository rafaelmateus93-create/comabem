import 'package:comabem/data/food_repository.dart';
import 'package:comabem/models/meal_entry.dart';
import 'package:comabem/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Targets.calculate', () {
    test('proteína escala com o peso corporal', () {
      final leve = Targets.calculate(
        sex: 'M',
        age: 30,
        heightCm: 180,
        weightKg: 70,
        activity: 'moderado',
        goal: 'manter',
      );
      final pesado = Targets.calculate(
        sex: 'M',
        age: 30,
        heightCm: 180,
        weightKg: 120,
        activity: 'moderado',
        goal: 'manter',
      );
      expect(pesado.protein, greaterThan(leve.protein));
      expect(leve.protein, (70 * 1.8).round());
    });

    test('cutting reduz calorias e aumenta proteína por quilo', () {
      const args = (age: 30, heightCm: 180.0, weightKg: 100.0);
      final manter = Targets.calculate(
        sex: 'M',
        age: args.age,
        heightCm: args.heightCm,
        weightKg: args.weightKg,
        activity: 'moderado',
        goal: 'manter',
      );
      final cutting = Targets.calculate(
        sex: 'M',
        age: args.age,
        heightCm: args.heightCm,
        weightKg: args.weightKg,
        activity: 'moderado',
        goal: 'cutting',
      );
      expect(cutting.kcal, lessThan(manter.kcal));
      expect(cutting.protein, greaterThan(manter.protein));
    });

    test('carboidrato nunca fica negativo em déficit agressivo', () {
      final t = Targets.calculate(
        sex: 'F',
        age: 60,
        heightCm: 150,
        weightKg: 140,
        activity: 'sedentario',
        goal: 'cutting',
      );
      expect(t.carbs, greaterThanOrEqualTo(0));
    });

    test('mais atividade significa mais calorias', () {
      int kcalPara(String atividade) => Targets.calculate(
            sex: 'M',
            age: 30,
            heightCm: 180,
            weightKg: 80,
            activity: atividade,
            goal: 'manter',
          ).kcal;
      expect(kcalPara('sedentario'), lessThan(kcalPara('moderado')));
      expect(kcalPara('moderado'), lessThan(kcalPara('atleta')));
    });
  });

  group('FoodRepository.normalize', () {
    test('remove acentos e caixa alta', () {
      expect(FoodRepository.normalize('Feijão'), 'feijao');
      expect(FoodRepository.normalize('AÇÚCAR'), 'acucar');
      expect(FoodRepository.normalize('Pêssego'), 'pessego');
    });

    test('busca sem acento encontra alimento acentuado', () {
      expect(FoodRepository.normalize('Pão de queijo').contains('pao'), isTrue);
    });
  });

  group('Refeições', () {
    test('todo tipo de refeição tem rótulo em português', () {
      for (final type in mealTypes) {
        expect(mealTypeLabels[type], isNotNull,
            reason: 'faltou rótulo para "$type"');
      }
    });

    test('inclui pré-treino e extras', () {
      expect(mealTypes, containsAll(['pre_treino', 'extra']));
    });
  });
}
