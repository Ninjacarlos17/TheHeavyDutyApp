import 'package:flutter/material.dart';
import '../data.dart';

const catalog = ['Pullover', 'Bench press', 'Squat', 'Deadlift', 'Lat pulldown'];

class SetEntry {
  String weight = '';
  String reps = '';
}

class Exercise {
  Exercise(this.name);
  final String name;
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
    final name = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => ListView(children: [
        for (final e in catalog)
          ListTile(title: Text(e), onTap: () => Navigator.pop(context, e)),
      ]),
    );
    if (name != null && mounted) setState(() => exercises.add(Exercise(name)));
  }

  void finish() {
    var total = 0.0;
    final done = <Map<String, dynamic>>[];
    for (final e in exercises) {
      final sets = <Map<String, dynamic>>[];
      for (final s in e.sets) {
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

  Widget field(int set, String label, ValueChanged<String> onChanged) => Expanded(
        child: Row(children: [
          Expanded(
            child: Semantics(
              label: 'Set $set, $label',
              child: TextField(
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
              Text(e.name, style: Theme.of(context).textTheme.titleLarge),
              for (final (i, s) in e.sets.indexed)
                Row(key: ObjectKey(s), children: [
                  Text('Set ${i + 1}'),
                  const SizedBox(width: 16),
                  field(i + 1, unit.value, (v) => s.weight = v),
                  const SizedBox(width: 24),
                  field(i + 1, 'reps', (v) => s.reps = v),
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
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                save(context, userDoc.collection('workouts').doc(),
                    {...w, 'comment': comment.text.trim()});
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
