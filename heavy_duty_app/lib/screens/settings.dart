import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Text(FirebaseAuth.instance.currentUser?.email ?? ''),
          const SizedBox(height: 24),
          const Text('Units'),
          ValueListenableBuilder(
            valueListenable: unit,
            builder: (context, value, _) => SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'kg', label: Text('kg')),
                ButtonSegment(value: 'lb', label: Text('lb')),
              ],
              selected: {value},
              onSelectionChanged: (s) {
                unit.value = s.first;
                save(context, userDoc, {'unit': s.first});
              },
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
              onPressed: () => showAboutDialog(
                      context: context,
                      applicationName: 'TheHeavyDutyApp',
                      children: const [
                        Text('Exercise data: free-exercise-db by yuhonas (public domain).')
                      ]),
              child: const Text('About and licenses')),
          OutlinedButton(
              onPressed: () {
                Navigator.popUntil(context, (r) => r.isFirst);
                FirebaseAuth.instance.signOut();
              },
              child: const Text('Log out')),
        ]),
      );
}
