import 'package:flutter/material.dart';

class AppTheme {
  static const Color parchmentBg = Color(0xFFFAF8F5);
  static const Color darkBg = Color(0xFF0F1418);
  static const Color emeraldPrimary = Color(0xFF0F6B4E);
  static const Color goldAccent = Color(0xFFC89B3C);

  static const Color wajhSilaBlue = Color(0xFF2563EB);
  static const Color wajhTawassutAmber = Color(0xFFD97706);
  static const Color wajhInfiradViolet = Color(0xFF7C3AED);

  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: parchmentBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: emeraldPrimary,
      brightness: Brightness.light,
    ),
    useMaterial3: true,
  );

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: darkBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: emeraldPrimary,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
  );
}
