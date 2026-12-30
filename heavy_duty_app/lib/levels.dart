import 'package:flutter/material.dart';

const levels = [
  ('Copper', Color(0xFFB87333)),
  ('Bronze', Color(0xFFCD7F32)),
  ('Silver', Color(0xFFC0C0C0)),
  ('Gold', Color(0xFFFFD700)),
  ('Platinum', Color(0xFFE5E4E2)),
  ('Emerald', Color(0xFF50C878)),
  ('Diamond', Color(0xFFB9F2FF)),
  ('Champion', Color(0xFFC44DFF)),
];

/// EDIT HERE: total kg (weight x reps) needed for each level, large muscles.
const thresholds = [0, 5000, 20000, 50000, 100000, 200000, 400000, 800000];

/// Fraction of the thresholds each muscle needs (not listed = 1).
const factors = {
  'Shoulders': 0.5, 'Triceps': 0.5, 'Biceps': 0.5, 'Calves': 0.5,
  'Adductors': 0.5, 'Abductors': 0.5,
  'Abs': 0.25, 'Forearms': 0.25, 'Neck': 0.25,
};

(String, Color) levelFor(String muscle, double kg) {
  final f = factors[muscle] ?? 1;
  return levels[thresholds.lastIndexWhere((t) => kg >= t * f)];
}
