import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets.dart';
import 'social.dart';
import 'users.dart';

/// Text ships in assets/forum.json; admin edits in Firestore override it.
class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  final content = rootBundle
      .loadString('assets/forum.json')
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final edits = db.collection('forum').snapshots();
  final admin = db.collection('admins').doc(myId).snapshots();
  String q = '';

  Future<void> edit(String id, String body) async {
    final text = TextEditingController(text: body);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit section'),
        content: TextField(controller: text, maxLines: 15),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, text.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    db.collection('forum').doc(id).set({'body': result}).catchError((e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not save: $e')));
    });
  }

  Widget body(String text) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final line in text.split('\n'))
          if (line.startsWith('### '))
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(line.substring(4),
                    style: Theme.of(context).textTheme.titleMedium))
          else
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(line)),
      ]);

  List<Widget> sectionBody(Map s, Map changed, bool isAdmin) {
    final String text = changed[s['id']] ?? s['body'];
    return [
      Padding(padding: const EdgeInsets.all(16), child: body(text)),
      if (isAdmin)
        TextButton(onPressed: () => edit(s['id'], text), child: const Text('Edit')),
    ];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: content,
        builder: (context, file) => StreamBuilder(
          stream: edits,
          builder: (context, saved) => StreamBuilder(
            stream: admin,
            builder: (context, a) {
              if (file.data == null) return const Center(child: CircularProgressIndicator());
              final changed = {
                for (final d in saved.data?.docs ?? []) d.id: d['body'] as String
              };
              final isAdmin = a.data?.exists ?? false;
              // Not a ListView: open sections must stay open while scrolling.
              return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Learn about HIT and Heavy Duty',
                    style: Theme.of(context).textTheme.titleLarge),
                TextField(
                  decoration: const InputDecoration(labelText: 'Search'),
                  onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
                ),
                body(file.data!['intro']),
                for (final chapter in file.data!['chapters'] as List)
                  ChevronTile(
                    key: ValueKey(chapter['title']),
                    title: chapter['title'],
                    // An entry without sections (Sources) shows its text directly.
                    children: chapter['sections'] == null
                        ? sectionBody(chapter, changed, isAdmin)
                        : [
                            for (final s in chapter['sections'] as List)
                              if ('${s['title']} ${changed[s['id']] ?? s['body']}'
                                  .toLowerCase()
                                  .contains(q))
                                ChevronTile(
                                  key: ValueKey(s['id']),
                                  title: s['title'],
                                  children: sectionBody(s, changed, isAdmin),
                                ),
                          ],
                  ),
              ]));
            },
          ),
        ),
      );
}