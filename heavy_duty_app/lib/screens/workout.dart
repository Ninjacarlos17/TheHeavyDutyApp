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

  Widget field(String label, ValueChanged<String> onChanged) => Expanded(
        child: TextField(
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label),
          onChanged: onChanged,
        ),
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
                  const SizedBox(width: 12),
                  field('kg', (v) => s.weight = v),
                  const SizedBox(width: 12),
                  field('reps', (v) => s.reps = v),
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
            // TODO: save the workout and show the summary screen.
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Finish workout (not saved yet)'),
            ),
          ],
        ),
      );
}
