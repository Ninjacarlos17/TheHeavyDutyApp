import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final username = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  bool busy = false;

  void say(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> submit() async {
    final name = username.text.trim();
    if (register && name.isEmpty) return say('Enter a username');
    setState(() => busy = true);
    final auth = FirebaseAuth.instance;
    try {
      if (register) {
        await auth.createUserWithEmailAndPassword(
            email: email.text.trim(), password: password.text);
        await userDoc.set({'username': name, 'unit': 'kg'});
      } else {
        await auth.signInWithEmailAndPassword(
            email: email.text.trim(), password: password.text);
      }
    } on FirebaseException catch (e) {
      say(e.message ?? e.code);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> reset() async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.text.trim());
      say('Check your email');
    } on FirebaseException catch (e) {
      say(e.message ?? e.code);
    }
  }

  Widget field(TextEditingController c, String label,
          {bool hide = false, TextInputType? type}) =>
      TextField(
          controller: c,
          obscureText: hide,
          keyboardType: type,
          decoration: InputDecoration(labelText: label));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            Text(register ? 'Create account' : 'Log in',
                style: Theme.of(context).textTheme.headlineMedium),
            if (register) field(username, 'Username'),
            field(email, 'Email', type: TextInputType.emailAddress),
            field(password, 'Password', hide: true),
            const SizedBox(height: 24),
            FilledButton(
                onPressed: busy ? null : submit,
                child: Text(register ? 'Sign up' : 'Log in')),
            TextButton(
                onPressed: () => setState(() => register = !register),
                child: Text(register ? 'I already have an account' : 'Create account')),
            if (!register)
              TextButton(onPressed: reset, child: const Text('Forgot password?')),
          ]),
        ),
      );
}
