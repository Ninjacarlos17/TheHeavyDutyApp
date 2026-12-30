import 'package:flutter/material.dart';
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
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                  final text = await ask(context, 'Bodyweight (kg)',
                      const TextInputType.numberWithOptions(decimal: true));
                  if (text == null || !context.mounted) return;
                  final kg = double.tryParse(text.replaceAll(',', '.'));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(kg == null || kg <= 0
                          ? 'Enter a valid weight'
                          : '$kg kg (not saved yet)')));
                },
                child: const Text('Enter bodyweight'),
              ),
            ],
          ),
        ),
      );
}
