import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/home.dart';

void main() => runApp(const HeavyDutyApp());

class HeavyDutyApp extends StatelessWidget {
  const HeavyDutyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TheHeavyDutyApp',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: tab, children: const [
            HomeScreen(),
            Center(child: Text('Social: coming soon')),
            Center(child: Text('Forum: coming soon')),
            Center(child: Text('Profile: coming soon')),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.groups), label: 'Social'),
            NavigationDestination(icon: Icon(Icons.menu_book), label: 'Forum'),
            // TODO: replace with the user's photo once accounts exist.
            NavigationDestination(
                icon: CircleAvatar(radius: 12, child: Icon(Icons.person, size: 16)),
                label: 'Profile'),
          ],
        ),
      );
}
