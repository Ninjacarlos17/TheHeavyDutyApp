import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../data.dart';
import '../muscle_map.dart';
import 'comments.dart';
import 'users.dart';

typedef Post = QueryDocumentSnapshot<Map<String, dynamic>>;

String get myId => FirebaseAuth.instance.currentUser!.uid;
CollectionReference<Map<String, dynamic>> get posts => userDoc.firestore.collection('posts');

final _groups = rootBundle.loadString('assets/exercises.json').then((s) => {
      for (final e in jsonDecode(s) as List) e['name'] as String: e['group'] as String
    });
final _body = rootBundle.loadString('assets/body.json').then((s) => jsonDecode(s) as List);
final _drawing = Future.wait<Object>([_groups, _body]);

Future<void> publish(ScaffoldMessengerState messenger, String id,
    Map<String, dynamic> workout) async {
  try {
    final me = (await userDoc.get()).data();
    await posts.doc(id).set({
      ...workout,
      'uid': myId,
      'username': me?['username'] ?? 'User',
      'photo': me?['photo'],
      'publishedAt': DateTime.now(),
      'rating': 0,
      'ratingSum': 0,
      'ratingCount': 0,
    });
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Could not share: $e')));
  }
}

Future<void> report(BuildContext context, String path) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await userDoc.firestore
        .collection('reports')
        .add({'path': path, 'by': myId, 'date': DateTime.now()});
    messenger.showSnackBar(const SnackBar(content: Text('Reported')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Could not report: $e')));
  }
}

class SocialScreen extends StatefulWidget {
  const SocialScreen({super.key});

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  String order = 'publishedAt';
  late var feed = query();

  Stream<QuerySnapshot<Map<String, dynamic>>> query() =>
      posts.orderBy(order, descending: true).limit(30).snapshots();

  @override
  Widget build(BuildContext context) => Column(children: [
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
              tooltip: 'Find user',
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const FindUser()))),
        ),
        const SizedBox(height: 4),
        Text("Community's workouts", style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'publishedAt', label: Text('Newest')),
            ButtonSegment(value: 'rating', label: Text('Top rated')),
          ],
          selected: {order},
          onSelectionChanged: (s) => setState(() {
            order = s.first;
            feed = query();
          }),
        ),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: blocked,
            builder: (context, ids, _) => StreamBuilder(
            stream: feed,
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Text('${snap.error}'));
              final docs = snap.data?.docs;
              if (docs == null) return const Center(child: CircularProgressIndicator());
              if (docs.isEmpty) return const Center(child: Text('No workouts shared yet'));
              return ListView(children: [
                for (final p in docs)
                  if (!ids.contains(p['uid'])) PostCard(p, key: ValueKey(p.id)),
              ]);
            },
          )),
        ),
      ]);
}

class PostHeader extends StatelessWidget {
  const PostHeader(this.data, {super.key});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final time = Duration(seconds: data['durationSec']);
    final count = data['ratingCount'] as num;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      UserLink(data['uid'], fallback: data['username'], subtitle: data['name']),
      Row(children: [
        SizedBox(
          width: 130,
          height: 130,
          child: FutureBuilder(
            future: _drawing,
            builder: (context, s) {
              if (s.data == null) return const SizedBox();
              final groups = s.data![0] as Map<String, String>;
              final red = Theme.of(context).colorScheme.primary;
              return SvgPicture.string(
                figure(s.data![1] as List, {
                  for (final e in data['exercises'] as List)
                    if (groups[e['name']] != null) groups[e['name']]!: red
                }),
                semanticsLabel: 'Muscles: '
                    '${{for (final e in data['exercises'] as List) groups[e['name']] ?? ''}.join(', ')}',
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: unit,
            builder: (context, u, _) => Text(
                'Total weight: ${fromKg((data['totalKg'] as num).toDouble()).round()} $u\n'
                'Total time: ${time.inHours}h ${time.inMinutes % 60}min\n'
                '${count == 0 ? 'No ratings yet' : '★ ${(data['rating'] as num).toStringAsFixed(1)} ($count)'}'),
          ),
        ),
      ]),
      if ((data['comment'] ?? '') != '') Text(data['comment']),
    ]);
  }
}

class PostCard extends StatefulWidget {
  const PostCard(this.post, {super.key});
  final Post post;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late final last = widget.post.reference
      .collection('comments')
      .orderBy('date', descending: true)
      .limit(1)
      .snapshots();

  void open() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => PostScreen(widget.post.reference)));

  void comments() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.viewInsetsOf(sheet).bottom + 8),
          child: SafeArea(
            child: SingleChildScrollView(
                child: Comments(widget.post.reference, owner: widget.post['uid'])),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PostHeader(widget.post.data()),
          StreamBuilder(
            stream: last,
            builder: (context, s) {
              final c = s.data?.docs ?? [];
              if (c.isEmpty || blocked.value.contains(c.first['uid'])) {
                return TextButton(onPressed: comments, child: const Text('Add a comment'));
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${c.first['username']}: ${c.first['text']}',
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                TextButton(onPressed: comments, child: const Text('View all comments')),
              ]);
            },
          ),
          OutlinedButton(onPressed: open, child: const Text('See more')),
          const Divider(),
        ]),
      );
}

class PostScreen extends StatefulWidget {
  const PostScreen(this.ref, {super.key});
  final DocumentReference<Map<String, dynamic>> ref;

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  late final post = widget.ref.snapshots();
  late final mine = widget.ref.collection('ratings').doc(myId).snapshots();

  void fail(Object e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> rate(int stars) async {
    final rating = widget.ref.collection('ratings').doc(myId);
    try {
      await widget.ref.firestore.runTransaction((t) async {
        final p = await t.get(widget.ref);
        final old = await t.get(rating);
        final int sum = p['ratingSum'] + stars - (old.exists ? old['stars'] : 0);
        final int count = p['ratingCount'] + (old.exists ? 0 : 1);
        t.set(rating, {'stars': stars});
        t.update(widget.ref,
            {'ratingSum': sum, 'ratingCount': count, 'rating': sum / count});
      });
    } catch (e) {
      fail(e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Workout')),
        body: SafeArea(child: StreamBuilder(
          stream: post,
          builder: (context, s) {
            final data = s.data?.data();
            if (data == null) return const Center(child: CircularProgressIndicator());
            final own = data['uid'] == myId;
            return ListView(padding: const EdgeInsets.all(16), children: [
              PostHeader(data),
              for (final e in data['exercises'] as List) ...[
                const SizedBox(height: 12),
                Text(e['name'], style: Theme.of(context).textTheme.titleMedium),
                for (final (i, set) in (e['sets'] as List).indexed)
                  Text(set['seconds'] != null
                      ? 'Set ${i + 1}: ${(set['seconds'] / 60).toStringAsFixed(1)} min'
                      : 'Set ${i + 1}: ${fromKg((set['kg'] as num).toDouble()).toStringAsFixed(1)} '
                          '${unit.value} × ${set['reps']} reps'),
              ],
              const Divider(),
              if (own)
                TextButton(
                    onPressed: () {
                      widget.ref.delete().catchError(fail);
                      Navigator.pop(context);
                    },
                    child: const Text('Remove from community'))
              else ...[
                StreamBuilder(
                  stream: mine,
                  builder: (context, r) {
                    final stars = r.data?.data()?['stars'] ?? 0;
                    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                            iconSize: 32,
                            tooltip: '$i stars',
                            isSelected: i <= stars,
                            icon: const Icon(Icons.star_border),
                            selectedIcon: const Icon(Icons.star),
                            onPressed: () => rate(i)),
                    ]);
                  },
                ),
                TextButton(
                    onPressed: () => report(context, widget.ref.path),
                    child: const Text('Report workout')),
              ],
              Comments(widget.ref, owner: data['uid']),
            ]);
          },
        )),
      );
}
