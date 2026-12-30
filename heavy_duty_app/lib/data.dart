import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

/// Weights are always stored in kg; the unit only changes what is shown.
final unit = ValueNotifier<String>('kg');
const lbPerKg = 2.20462262;

double toKg(double v) => unit.value == 'lb' ? v / lbPerKg : v;
double fromKg(double kg) => unit.value == 'lb' ? kg * lbPerKg : kg;
double? parseNumber(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

DocumentReference<Map<String, dynamic>> get userDoc => FirebaseFirestore
    .instanceFor(app: Firebase.app(), databaseId: 'hitapp')
    .collection('users')
    .doc(FirebaseAuth.instance.currentUser!.uid);

/// Not awaited on purpose: offline, Firestore syncs later.
void save(BuildContext context, DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic> data) {
  final messenger = ScaffoldMessenger.of(context);
  ref.set(data, SetOptions(merge: true)).then((_) {}, onError: (e) {
    messenger.showSnackBar(SnackBar(content: Text('Could not save: $e')));
  });
}
