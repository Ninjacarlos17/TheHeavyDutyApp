import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../muscle_map.dart';
import '../widgets.dart';
import 'social.dart';

FirebaseFirestore get db => userDoc.firestore;
final blocked = ValueNotifier<Set<String>>({});

/// Claims a unique username and writes the public profile.
Future<void> claim(String name, String? photo) async {
  if (!RegExp(r'^[A-Za-z0-9_.]{3,20}$').hasMatch(name)) {
    throw 'Use 3-20 letters, numbers, _ or .';
  }
  final lower = name.toLowerCase();
  final uid = myId;
  final profile = db.collection('profiles').doc(uid);
  final wanted = db.collection('usernames').doc(lower);
  await db.runTransaction((t) async {
    final taken = await t.get(wanted);
    final old = await t.get(profile);
    if (taken.exists && taken['uid'] != uid) throw 'Username already taken';
    if (old.exists && old['usernameLower'] != lower) {
      t.delete(db.collection('usernames').doc(old['usernameLower']));
    }
    t.set(wanted, {'uid': uid});
    t.set(profile, {'username': name, 'usernameLower': lower, 'photo': photo});
  });
  await userDoc.set({'username': name}, SetOptions(merge: true));
}

/// Creates the public profile for accounts that do not have one yet.
Future<void> syncProfile() async {
  try {
    final me = await userDoc.snapshots().firstWhere((d) => d.data()?['username'] != null);
    if ((await db.collection('profiles').doc(myId).get()).exists) return;
    await claim(me['username'], me.data()?['photo']);
  } catch (_) {
    // Taken or invalid name: the user picks another in Edit profile.
  }
}

void openProfile(BuildContext context, String uid) {
  if (uid == myId) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfile(uid)));
}

/// Current photo and name of a user; tapping opens their profile.
class UserLink extends StatelessWidget {
  const UserLink(this.uid, {super.key, required this.fallback, this.subtitle, this.trailing});
  final String uid, fallback;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: db.collection('profiles').doc(uid).snapshots(),
        builder: (context, s) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Avatar(s.data?.data()?['photo'], radius: 18),
          title: Text(s.data?.data()?['username'] ?? fallback),
          subtitle: subtitle == null ? null : Text(subtitle!),
          trailing: trailing,
          onTap: () => openProfile(context, uid),
        ),
      );
}

class FollowCounts extends StatelessWidget {
  const FollowCounts(this.uid, {super.key});
  final String uid;

  Widget count(String field, String label) => StreamBuilder(
        stream: db.collection('follows').where(field, isEqualTo: uid).snapshots(),
        builder: (context, s) => Text('${s.data?.size ?? 0} $label'),
      );

  @override
  Widget build(BuildContext context) => Wrap(
      spacing: 12, children: [count('to', 'Followers'), count('from', 'Following')]);
}

class PublicProfile extends StatelessWidget {
  const PublicProfile(this.uid, {super.key});
  final String uid;

  @override
  Widget build(BuildContext context) {
    final follow = db.collection('follows').doc('${myId}_$uid');
    final block = userDoc.collection('blocked').doc(uid);
    final shared = posts.where('uid', isEqualTo: uid);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: blocked,
          builder: (context, ids, _) => ListView(padding: const EdgeInsets.all(24), children: [
            UserLink(uid, fallback: 'User'),
            FollowCounts(uid),
            Wrap(spacing: 8, children: [
              if (!ids.contains(uid))
                StreamBuilder(
                  stream: follow.snapshots(),
                  builder: (context, s) {
                    final following = s.data?.exists ?? false;
                    return FilledButton(
                        onPressed: () => following
                            ? follow.delete()
                            : follow.set({'from': myId, 'to': uid}),
                        child: Text(following ? 'Unfollow' : 'Follow'));
                  },
                ),
              OutlinedButton(
                  onPressed: () {
                    if (ids.contains(uid)) {
                      block.delete();
                    } else {
                      block.set({'date': DateTime.now()});
                      follow.delete().catchError((_) {});
                    }
                  },
                  child: Text(ids.contains(uid) ? 'Unblock' : 'Block')),
              OutlinedButton(
                  onPressed: () => report(context, 'profiles/$uid'),
                  child: const Text('Report')),
            ]),
            if (!ids.contains(uid)) ...[
              const SizedBox(height: 16),
              const Text('Based on shared workouts'),
              MuscleMap(source: shared),
              StreamBuilder(
                stream: shared.snapshots(),
                builder: (context, s) => Column(children: [
                  MonthCalendar([
                    for (final d in s.data?.docs ?? [])
                      (d['startedAt'] as Timestamp).toDate()
                  ]),
                  for (final p in s.data?.docs ?? []) PostCard(p, key: ValueKey(p.id)),
                ]),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

class FindUser extends StatefulWidget {
  const FindUser({super.key});

  @override
  State<FindUser> createState() => _FindUserState();
}

class _FindUserState extends State<FindUser> {
  String q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Find user')),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Search by username'),
              onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
            ),
            if (q.isNotEmpty)
              StreamBuilder(
                stream: db
                    .collection('profiles')
                    .where('usernameLower', isGreaterThanOrEqualTo: q)
                    .where('usernameLower', isLessThan: '$q\uf8ff')
                    .limit(20)
                    .snapshots(),
                builder: (context, s) => Column(children: [
                  for (final d in s.data?.docs ?? [])
                    if (d.id != myId) UserLink(d.id, fallback: d['username']),
                  if (s.data?.docs.isEmpty ?? false) const Text('No users found'),
                ]),
              ),
          ]),
        ),
      );
}
