import 'package:flutter/material.dart';

const Color kSeedColor = Color(0xFF2E7D32);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kSeedColor);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surfaceContainerLowest,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: scheme.surfaceContainerLowest,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      isDense: true,
    ),
    // Nunca usar largura mínima infinita aqui: dentro de Row os botões
    // estouram o layout e ficam invisíveis (bug dos botões de água na v0.2.0).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

/// Cores fixas para os três macros, usadas em barras e legendas.
const Color kProteinColor = Color(0xFFD32F2F);
const Color kCarbsColor = Color(0xFFF9A825);
const Color kFatColor = Color(0xFF1976D2);
