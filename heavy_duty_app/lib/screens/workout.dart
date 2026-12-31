import 'package:flutter/material.dart';
import '../data.dart';
import '../widgets.dart';
import 'picker.dart';
import 'social.dart';

class SetEntry {
  String weight = '';
  String reps = '';
  String minutes = '';
}

class Exercise {
  Exercise(this.name, this.cardio);
  final String name;
  final bool cardio;
  final sets = [SetEntry()];
}

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.name});
  final String name;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final startedAt = DateTime.now();
  final exercises = <Exercise>[];

  Future<void> addExercise() async {
    final name = await Navigator.push<(String, bool)>(
        context, MaterialPageRoute(builder: (_) => const ExercisePicker()));
    if (name != null && mounted) setState(() => exercises.add(Exercise(name.$1, name.$2)));
  }

  void finish() {
    var total = 0.0;
    final done = <Map<String, dynamic>>[];
    for (final e in exercises) {
      final sets = <Map<String, dynamic>>[];
      for (final s in e.sets) {
        if (e.cardio) {
          final min = parseNumber(s.minutes) ?? 0;
          if (min > 0) sets.add({'seconds': (min * 60).round()});
          continue;
        }
        final kg = toKg(parseNumber(s.weight) ?? 0);
        final reps = int.tryParse(s.reps.trim()) ?? 0;
        if (reps <= 0) continue;
        total += kg * reps;
        sets.add({'kg': kg, 'reps': reps});
      }
      if (sets.isNotEmpty) done.add({'name': e.name, 'sets': sets});
    }
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => SummaryScreen(workout: {
                  'name': widget.name,
                  'startedAt': startedAt,
                  'durationSec': DateTime.now().difference(startedAt).inSeconds,
                  'totalKg': total,
                  'exercises': done,
                })));
  }

  Widget field(int set, String label, String initial, ValueChanged<String> onChanged) => Expanded(
        child: Row(children: [
          Expanded(
            child: Semantics(
              label: 'Set $set, $label',
              child: TextFormField(
                initialValue: initial,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.numberWithOptions(decimal: label != 'reps'),
                onChanged: onChanged,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ExcludeSemantics(child: Text(label)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final e in exercises) ...[
              Row(key: ObjectKey(e), children: [
                Expanded(
                    child: Text(e.name, style: Theme.of(context).textTheme.titleLarge)),
                IconButton(
                    tooltip: 'Delete exercise',
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      if (await confirm(context, 'Delete ${e.name}?') && mounted) {
                        setState(() => exercises.remove(e));
                      }
                    }),
              ]),
              for (final (i, s) in e.sets.indexed)
                Row(key: ObjectKey(s), children: [
                  Text('Set ${i + 1}'),
                  const SizedBox(width: 16),
                  if (e.cardio)
                    field(i + 1, 'min', s.minutes, (v) => s.minutes = v)
                  else ...[
                    field(i + 1, unit.value, s.weight, (v) => s.weight = v),
                    const SizedBox(width: 24),
                    field(i + 1, 'reps', s.reps, (v) => s.reps = v),
                  ],
                  if (e.sets.length > 1)
                    IconButton(
                        tooltip: 'Delete set ${i + 1}',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => e.sets.remove(s))),
                ]),
              TextButton.icon(
                onPressed: () => setState(() => e.sets.add(SetEntry())),
                icon: const Icon(Icons.add),
                label: const Text('Add set'),
              ),
              const Divider(),
            ],
            OutlinedButton.icon(
              onPressed: addExercise,
              icon: const Icon(Icons.add),
              label: const Text('Add exercise'),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: finish, child: const Text('Finish workout')),
          ],
        ),
      );
}

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, required this.workout});
  final Map<String, dynamic> workout;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final comment = TextEditingController();
  bool share = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final time = Duration(seconds: w['durationSec']);
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(title: Text(w['name']), automaticallyImplyLeading: false),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Total weight: ${fromKg(w['totalKg']).toStringAsFixed(1)} ${unit.value}'),
            const SizedBox(height: 8),
            Text('Total time: ${time.inHours}h ${time.inMinutes % 60}min'),
            const SizedBox(height: 16),
            TextField(
              controller: comment,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Comments'),
            ),
            SwitchListTile(
              title: const Text('Share with the community'),
              value: share,
              onChanged: (v) => setState(() => share = v),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                final ref = userDoc.collection('workouts').doc();
                final data = {...w, 'comment': comment.text.trim()};
                save(context, ref, data);
                if (share) publish(ScaffoldMessenger.of(context), ref.id, data);
                Navigator.pop(context);
              },
              child: const Text('Save workout'),
            ),
          ],
        ),
      ),
    );
  }
}
