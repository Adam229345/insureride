import 'package:flutter/material.dart';

const brandRed = Color(0xFFC8003A);

/// Change this to your currency, e.g. 'RM' or 'S$'.
const currency = r'$';

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: brandRed)
      .copyWith(primary: brandRed, onPrimary: Colors.white),
  scaffoldBackgroundColor: const Color(0xFFFAF7F8),
  appBarTheme: const AppBarTheme(
    backgroundColor: brandRed,
    foregroundColor: Colors.white,
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: brandRed,
    foregroundColor: Colors.white,
  ),
  cardTheme: const CardThemeData(
    color: Colors.white,
    margin: EdgeInsets.only(bottom: 12),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(),
  ),
);
