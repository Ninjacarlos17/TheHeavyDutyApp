import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'data.dart';
import 'levels.dart';
import 'widgets.dart';

/// Lights the muscles trained in the last 7 days with their all-time level.
class MuscleMap extends StatefulWidget {
  const MuscleMap({super.key, this.source});

  /// Defaults to the signed-in user's own workouts.
  final Query<Map<String, dynamic>>? source;

  @override
  State<MuscleMap> createState() => _MuscleMapState();
}

class _MuscleMapState extends State<MuscleMap> {
  final catalog = rootBundle.loadString('assets/exercises.json').then((s) => {
        for (final e in jsonDecode(s) as List) e['name'] as String: e['group'] as String
      });
  final body = rootBundle.loadString('assets/body.json').then((s) => jsonDecode(s) as List);
  late final workouts =
      (widget.source ?? userDoc.collection('workouts')).snapshots();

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
                FutureBuilder(
                  future: body,
                  builder: (context, parts) => AspectRatio(
                    aspectRatio: 1,
                    child: parts.data == null
                        ? const SizedBox()
                        : SvgPicture.string(figure(parts.data!, colors),
                            excludeFromSemantics: true),
                  ),
                ),
                if (recent.isEmpty) const Text('No muscles trained yet'),
                for (final m in recent)
                  Text('$m: ${levelFor(m, total[m] ?? 0).$1}'),
                ChevronTile(title: 'All levels', children: [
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

/// Which muscle group colours each part of the drawing.
const slugs = {
  'chest': 'Chest', 'abs': 'Abs', 'obliques': 'Abs', 'biceps': 'Biceps',
  'triceps': 'Triceps', 'deltoids': 'Shoulders', 'forearm': 'Forearms',
  'neck': 'Neck', 'quadriceps': 'Quadriceps', 'adductors': 'Adductors',
  'calves': 'Calves', 'gluteal': 'Glutes', 'hamstring': 'Hamstrings',
  'upper-back': 'Back', 'lower-back': 'Back', 'trapezius': 'Back',
};

/// Front and back views side by side. Paths: react-native-body-highlighter (MIT).
String figure(List parts, Map<String, Color> colors) {
  final svg = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1448 1448">');
  for (final part in parts) {
    var color = colors[slugs[part[0]]];
    // The drawing has no abductors, so they share the glutes.
    if (part[0] == 'gluteal') color ??= colors['Abductors'];
    final hex = color == null
        ? '3a3a3a'
        : color.toARGB32().toRadixString(16).substring(2);
    for (final d in part[1]) {
      svg.write('<path fill="#$hex" d="$d"/>');
    }
  }
  return '$svg</svg>';
}
