import 'package:flutter/material.dart';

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
    for (final e in exercises) {
      for (final s in e.sets) {
        final kg = double.tryParse(s.weight.replaceAll(',', '.')) ?? 0;
        total += kg * (int.tryParse(s.reps) ?? 0);
      }
    }
    final time = DateTime.now().difference(startedAt);
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) =>
                SummaryScreen(name: widget.name, totalKg: total, time: time)));
  }

  Widget field(int set, String unit, ValueChanged<String> onChanged) => Expanded(
        child: Row(children: [
          Expanded(
            child: Semantics(
              label: 'Set $set, $unit',
              child: TextField(
                textAlign: TextAlign.end,
                keyboardType: TextInputType.numberWithOptions(decimal: unit == 'kg'),
                onChanged: onChanged,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ExcludeSemantics(child: Text(unit)),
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
                  field(i + 1, 'kg', (v) => s.weight = v),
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

class SummaryScreen extends StatelessWidget {
  const SummaryScreen(
      {super.key, required this.name, required this.totalKg, required this.time});
  final String name;
  final double totalKg;
  final Duration time;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name)),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Total weight: ${totalKg.toStringAsFixed(1)} kg'),
            const SizedBox(height: 8),
            Text('Total time: ${time.inHours}h ${time.inMinutes % 60}min'),
            const SizedBox(height: 16),
            // TODO: save the comment and the workout; add the muscle map.
            const TextField(
              maxLines: 3,
              decoration: InputDecoration(labelText: 'Comments'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK (not saved yet)'),
            ),
          ],
        ),
      );
}