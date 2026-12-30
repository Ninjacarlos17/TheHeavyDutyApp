import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Exercises grouped by muscle. Returns the chosen name and whether it is cardio.
class ExercisePicker extends StatefulWidget {
  const ExercisePicker({super.key});

  @override
  State<ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<ExercisePicker> {
  final data = rootBundle.loadString('assets/exercises.json');
  final open = <String>{};
  String query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add exercise')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(labelText: 'Search'),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<String>(
              future: data,
              builder: (context, snap) {
                if (snap.hasError) return Center(child: Text('${snap.error}'));
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final groups = <String, List<String>>{};
                for (final e in jsonDecode(snap.data!) as List) {
                  final String name = e['name'];
                  if (name.toLowerCase().contains(query)) {
                    groups.putIfAbsent(e['group'], () => []).add(name);
                  }
                }
                return ListView(children: [
                  for (final g in groups.entries)
                    ExpansionTile(
                      key: PageStorageKey(g.key),
                      title: Text(g.key),
                      trailing: Icon(open.contains(g.key)
                          ? Icons.expand_more
                          : Icons.chevron_right),
                      initiallyExpanded: open.contains(g.key),
                      onExpansionChanged: (v) => setState(
                          () => v ? open.add(g.key) : open.remove(g.key)),
                      children: [
                        for (final name in g.value)
                          ListTile(
                              title: Text(name),
                              onTap: () => Navigator.pop(
                                  context, (name, g.key == 'Cardio'))),
                      ],
                    ),
                ]);
              },
            ),
          ),
        ]),
      );
}
