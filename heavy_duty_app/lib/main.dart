import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'firebase_options.dart';
import 'theme.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'screens/profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(
    title: 'TheHeavyDutyApp',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snap.data == null ? const AuthScreen() : Shell(key: ValueKey(snap.data!.uid));
      },
    ),
  ));
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    unit.value = 'kg';
    userDoc.get().then((DocumentSnapshot<Map<String, dynamic>> d) {
      unit.value = d.data()?['unit'] ?? 'kg';
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: tab, children: const [
            HomeScreen(),
            Center(child: Text('Social: coming soon')),
            Center(child: Text('Forum: coming soon')),
            ProfileScreen(),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.groups), label: 'Social'),
            NavigationDestination(icon: Icon(Icons.menu_book), label: 'Forum'),
            NavigationDestination(
                icon: CircleAvatar(radius: 12, child: Icon(Icons.person, size: 16)),
                label: 'Profile'),
          ],
        ),
      );
}
