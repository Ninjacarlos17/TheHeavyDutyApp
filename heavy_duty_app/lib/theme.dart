import 'package:flutter/material.dart';

const red = Color(0xFFFF4D4D);

final appTheme = ThemeData(
  colorScheme: const ColorScheme.dark(
    primary: red,
    onPrimary: Colors.black,
    secondaryContainer: Color(0xFF4A1515),
    onSecondaryContainer: red,
    surface: Colors.black,
    onSurface: Colors.white,
  ),
  scaffoldBackgroundColor: Colors.black,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
  ),
);
