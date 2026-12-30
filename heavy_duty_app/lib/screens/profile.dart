import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data.dart';
import '../muscle_map.dart';
import '../widgets.dart';
import 'settings.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final month = DateTime(DateTime.now().year, DateTime.now().month);
  final me = userDoc.snapshots();
  late final workouts = userDoc
      .collection('workouts')
      .where('startedAt', isGreaterThanOrEqualTo: month)
      .snapshots();
  final weights = userDoc
      .collection('bodyweight')
      .orderBy('date', descending: true)
      .limit(30)
      .snapshots();

  Future<void> changePhoto() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 200, maxHeight: 200, imageQuality: 70);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) save(context, userDoc, {'photo': base64Encode(bytes)});
  }

  Future<void> changeName() async {
    var value = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Username'),
        content: TextField(autofocus: true, onChanged: (v) => value = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, value.trim()),
              child: const Text('OK')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && mounted) {
      save(context, userDoc, {'username': name});
    }
  }

  void edit() => showModalBottomSheet(
        context: context,
        builder: (sheet) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
                title: const Text('Change photo'),
                onTap: () {
                  Navigator.pop(sheet);
                  changePhoto();
                }),
            ListTile(
                title: const Text('Change username'),
                onTap: () {
                  Navigator.pop(sheet);
                  changeName();
                }),
          ]),
        ),
      );

  Widget calendar(Set<int> trained) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final red = Theme.of(context).colorScheme.primary;
    return Column(children: [
      Text('${month.month}/${month.year}'),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: [
          for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Center(child: Text(d)),
          for (var i = 1; i < month.weekday; i++) const SizedBox(),
          for (var d = 1; d <= days; d++)
            Semantics(
              label: trained.contains(d) ? 'Day $d, workout' : 'Day $d',
              excludeSemantics: true,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: trained.contains(d) ? red : null),
                child: Text('$d',
                    style: TextStyle(color: trained.contains(d) ? Colors.black : null)),
              ),
            ),
        ],
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          StreamBuilder(
            stream: me,
            builder: (context, s) {
              final data = s.data?.data();
              return Row(children: [
                Avatar(data?['photo'], radius: 36),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(data?['username'] ?? 'No username',
                        style: Theme.of(context).textTheme.titleLarge),
                    // Placeholder until the social section exists.
                    const Text('0 Followers · 0 Following'),
                    OutlinedButton(onPressed: edit, child: const Text('Edit profile')),
                  ]),
                ),
                IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.settings),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()))),
              ]);
            },
          ),
          const SizedBox(height: 24),
          const MuscleMap(),
          const SizedBox(height: 24),
          StreamBuilder(
            stream: workouts,
            builder: (context, s) => calendar({
              for (final d in s.data?.docs ?? [])
                if ((d['startedAt'] as Timestamp).toDate().month == month.month)
                  (d['startedAt'] as Timestamp).toDate().day
            }),
          ),
          const SizedBox(height: 24),
          Text('Bodyweight', style: Theme.of(context).textTheme.titleLarge),
          StreamBuilder(
            stream: weights,
            builder: (context, s) => ValueListenableBuilder(
              valueListenable: unit,
              builder: (context, u, _) {
                final values = [
                  for (final d in (s.data?.docs ?? []).reversed)
                    fromKg((d['kg'] as num).toDouble())
                ];
                if (values.isEmpty) return const Text('No entries yet');
                final sorted = [...values]..sort();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Latest: ${values.last.toStringAsFixed(1)} $u · '
                      'min ${sorted.first.toStringAsFixed(1)} · '
                      'max ${sorted.last.toStringAsFixed(1)}'),
                  const SizedBox(height: 12),
                  SizedBox(
                      height: 120,
                      width: double.infinity,
                      child: CustomPaint(
                          painter: Chart(values, sorted.first, sorted.last,
                              Theme.of(context).colorScheme.primary))),
                ]);
              },
            ),
          ),
        ],
      );
}

class Chart extends CustomPainter {
  Chart(this.values, this.min, this.max, this.color);
  final List<double> values;
  final double min, max;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1 ? size.width / 2 : i * size.width / (values.length - 1);
      final y = max == min
          ? size.height / 2
          : size.height - (values[i] - min) / (max - min) * size.height;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      canvas.drawCircle(Offset(x, y), 3, paint);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(Chart old) => true;
}
