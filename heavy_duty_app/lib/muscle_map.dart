import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'levels.dart';

/// Lights the muscles trained in the last 7 days with their all-time level.
class MuscleMap extends StatefulWidget {
  const MuscleMap({super.key});

  @override
  State<MuscleMap> createState() => _MuscleMapState();
}

class _MuscleMapState extends State<MuscleMap> {
  final catalog = rootBundle.loadString('assets/exercises.json').then((s) => {
        for (final e in jsonDecode(s) as List) e['name'] as String: e['group'] as String
      });
  final workouts = userDoc.collection('workouts').snapshots();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: catalog,
        builder: (context, muscles) => StreamBuilder(
          stream: workouts,
          builder: (context, snap) {
            final total = <String, double>{};
            final recent = <String>{};
            final weekAgo = DateTime.now().subtract(const Duration(days: 7));
            for (final w in snap.data?.docs ?? []) {
              final isRecent = (w['startedAt'] as Timestamp).toDate().isAfter(weekAgo);
              for (final e in w['exercises'] as List) {
                final m = muscles.data?[e['name']];
                if (m == null || m == 'Cardio') continue;
                for (final s in e['sets'] as List) {
                  total[m] = (total[m] ?? 0.0) + ((s['kg'] ?? 0) * (s['reps'] ?? 0)).toDouble();
                }
                if (isRecent) recent.add(m);
              }
            }
            final colors = {for (final m in recent) m: levelFor(m, total[m] ?? 0).$2};
            return ValueListenableBuilder(
              valueListenable: unit,
              builder: (context, u, _) => Column(children: [
                Text('Muscles, last 7 days',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ExcludeSemantics(
                    child: CustomPaint(
                        size: const Size(260, 230), painter: Body(colors))),
                if (recent.isEmpty) const Text('No muscles trained yet'),
                for (final m in recent)
                  Text('$m: ${levelFor(m, total[m] ?? 0).$1}'),
                ExpansionTile(title: const Text('All levels'), children: [
                  for (final e in total.entries)
                    ListTile(
                        title: Text('${e.key}: ${levelFor(e.key, e.value).$1}'),
                        subtitle: Text('${fromKg(e.value).round()} $u lifted')),
                ]),
              ]),
            );
          },
        ),
      );
}

class Body extends CustomPainter {
  Body(this.colors);
  final Map<String, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    // x, y, width, height, mirrored around the figure's centre line.
    void part(double cx, String? m, double x, double y, double w, double h) {
      final paint = Paint()..color = colors[m] ?? const Color(0xFF3A3A3A);
      for (final left in [cx + x, cx - x - w]) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(left, y, w, h), const Radius.circular(5)),
            paint);
      }
    }

    for (final cx in [65.0, 195.0]) {
      part(cx, null, 0, 0, 10, 20); // head
      part(cx, 'Neck', 0, 22, 6, 8);
      part(cx, 'Shoulders', 22, 32, 14, 16);
      part(cx, 'Forearms', 35, 84, 9, 34);
    }
    // Front (left figure)
    part(65, 'Chest', 1, 32, 20, 22);
    part(65, 'Biceps', 27, 50, 10, 32);
    part(65, 'Abs', 1, 56, 14, 44);
    part(65, 'Abductors', 17, 100, 7, 22);
    part(65, 'Quadriceps', 4, 103, 13, 60);
    part(65, 'Adductors', 0, 110, 4, 34);
    part(65, 'Calves', 5, 168, 10, 50);
    // Back (right figure)
    part(195, 'Back', 1, 32, 20, 62);
    part(195, 'Triceps', 27, 50, 10, 32);
    part(195, 'Glutes', 1, 96, 18, 22);
    part(195, 'Hamstrings', 3, 121, 14, 44);
    part(195, 'Calves', 5, 168, 10, 50);
  }

  @override
  bool shouldRepaint(Body old) => true;
}
