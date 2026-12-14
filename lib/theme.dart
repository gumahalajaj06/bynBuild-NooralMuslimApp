import 'package:flutter/material.dart';

class NoorColors {
  static const emerald = Color(0xFF075B46);
  static const deep = Color(0xFF063D32);
  static const midnight = Color(0xFF092720);
  static const gold = Color(0xFFD8B978);
  static const ivory = Color(0xFFF8F5EC);
  static const dark = Color(0xFF101C19);
}

class NoorTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: NoorColors.emerald,
      brightness: b,
    ).copyWith(
      primary: dark ? NoorColors.gold : NoorColors.emerald,
      secondary: NoorColors.gold,
      surface: dark ? NoorColors.dark : NoorColors.ivory,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: scheme.onSurface,
      ),
    );
  }
}

const noorGradient = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [NoorColors.emerald, NoorColors.deep, NoorColors.midnight],
);
