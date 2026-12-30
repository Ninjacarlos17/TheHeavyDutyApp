import 'package:flutter/material.dart';
import '../data.dart';
import '../widgets.dart';
import 'workout.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<String?> ask(BuildContext context, String title, TextInputType type) {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          keyboardType: type,
          decoration: InputDecoration(labelText: title),
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, value.trim()), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: Logo(size: 200)),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () async {
                  final name = await ask(context, 'Workout name', TextInputType.text);
                  if (name == null || name.isEmpty || !context.mounted) return;
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => WorkoutScreen(name: name)));
                },
                child: const Text('New workout'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final text = await ask(context, 'Bodyweight (${unit.value})',
                      const TextInputType.numberWithOptions(decimal: true));
                  if (text == null || !context.mounted) return;
                  final v = parseNumber(text);
                  if (v == null || v <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter a valid weight')));
                    return;
                  }
                  final now = DateTime.now();
                  final day = now.toIso8601String().substring(0, 10);
                  save(context, userDoc.collection('bodyweight').doc(day),
                      {'kg': toKg(v), 'date': now});
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bodyweight saved')));
                },
                child: const Text('Enter bodyweight'),
              ),
            ],
          ),
        ),
      );
}
