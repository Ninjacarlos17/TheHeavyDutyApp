import 'dart:convert';
import 'package:flutter/material.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Image.asset('assets/logo.png',
            width: size, height: size, semanticLabel: 'TheHeavyDutyApp logo'),
        Text('TheHeavyDutyApp',
            style: TextStyle(
                color: Theme.of(context).colorScheme.primary, fontSize: 24)),
      ]);
}

/// The photo is a small image stored as base64 in the user document.
class Avatar extends StatelessWidget {
  const Avatar(this.photo, {super.key, required this.radius});
  final String? photo;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundImage: photo == null ? null : MemoryImage(base64Decode(photo!)),
        child: photo == null ? Icon(Icons.person, size: radius * 1.3) : null,
      );
}
