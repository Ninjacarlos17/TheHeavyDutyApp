import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'firebase_options.dart';
import 'theme.dart';
import 'widgets.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'screens/forum.dart';
import 'screens/profile.dart';
import 'screens/social.dart';
import 'screens/users.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['react-native-body-highlighter'],
        await rootBundle.loadString('assets/body_license.txt'));
  });
  runApp(MaterialApp(
    title: 'TheHeavyDutyApp',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: const Gate(),
  ));
}

/// Shows the loading screen until the session is known (at least 1.5 s).
class Gate extends StatefulWidget {
  const Gate({super.key});

  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  final wait = Future<void>.delayed(const Duration(milliseconds: 1500));
  final auth = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) => FutureBuilder(
      future: wait,
      builder: (context, delay) => StreamBuilder<User?>(
        stream: auth,
        builder: (context, snap) {
          if (delay.connectionState != ConnectionState.done ||
              snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: Logo(size: 220)));
          }
          return snap.data == null
              ? const AuthScreen()
              : Shell(key: ValueKey(snap.data!.uid));
        },
      ));
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  final me = userDoc.snapshots();
  late final blocks = userDoc.collection('blocked').snapshots().listen(
      (s) => blocked.value = {for (final d in s.docs) d.id});

  @override
  void dispose() {
    blocks.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unit.value = 'kg';
    blocked.value = {};
    blocks.resume();
    syncProfile();
    userDoc.get().then((DocumentSnapshot<Map<String, dynamic>> d) {
      unit.value = d.data()?['unit'] ?? 'kg';
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: tab, children: const [
            HomeScreen(),
            SocialScreen(),
            ForumScreen(),
            ProfileScreen(),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            const NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            const NavigationDestination(icon: Icon(Icons.groups), label: 'Social'),
            const NavigationDestination(icon: Icon(Icons.menu_book), label: 'Forum'),
            NavigationDestination(
                icon: StreamBuilder(
                    stream: me,
                    builder: (context, s) => Avatar(s.data?.data()?['photo'], radius: 12)),
                label: 'Profile'),
          ],
        ),
      );
}
