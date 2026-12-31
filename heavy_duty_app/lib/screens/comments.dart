import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../widgets.dart';
import 'social.dart';
import 'users.dart';

class Comments extends StatefulWidget {
  const Comments(this.post, {super.key, required this.owner});
  final DocumentReference<Map<String, dynamic>> post;
  final String owner;

  @override
  State<Comments> createState() => _CommentsState();
}

class _CommentsState extends State<Comments> {
  late final comments = widget.post.collection('comments').orderBy('date').snapshots();
  final text = TextEditingController();

  void fail(Object e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> send() async {
    final value = text.text.trim();
    if (value.isEmpty) return;
    text.clear();
    try {
      final me = (await userDoc.get()).data();
      await widget.post.collection('comments').add({
        'uid': myId,
        'username': me?['username'] ?? 'User',
        'text': value,
        'date': DateTime.now(),
      });
    } catch (e) {
      fail(e);
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        ValueListenableBuilder(
          valueListenable: blocked,
          builder: (context, ids, _) => StreamBuilder(
            stream: comments,
            builder: (context, c) => Column(children: [
              for (final d in c.data?.docs ?? [])
                if (!ids.contains(d['uid']))
                  UserLink(
                    d['uid'],
                    fallback: d['username'],
                    subtitle: d['text'],
                    trailing: d['uid'] == myId || widget.owner == myId
                        ? IconButton(
                            tooltip: 'Delete comment',
                            icon: const Icon(Icons.delete),
                            onPressed: () async {
                              if (await confirm(context, 'Delete this comment?')) {
                                d.reference.delete().catchError(fail);
                              }
                            })
                        : IconButton(
                            tooltip: 'Report comment',
                            icon: const Icon(Icons.flag),
                            onPressed: () => report(context, d.reference.path)),
                  ),
            ]),
          ),
        ),
        TextField(
          controller: text,
          maxLength: 500,
          decoration: InputDecoration(
              labelText: 'Add a comment',
              suffixIcon: IconButton(
                  tooltip: 'Post', icon: const Icon(Icons.send), onPressed: send)),
        ),
      ]);
}
