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

/// Current month with the trained days filled in.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar(this.dates, {super.key});
  final List<DateTime> dates;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final trained = {
      for (final d in dates)
        if (d.year == now.year && d.month == now.month) d.day
    };
    return Column(children: [
      Text('${month.month}/${month.year}'),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: [
          for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Center(child: Text(d)),
          for (var i = 1; i < month.weekday; i++) const SizedBox(),
          for (var d = 1; d <= DateTime(now.year, now.month + 1, 0).day; d++)
            Semantics(
              label: trained.contains(d) ? 'Day $d, workout' : 'Day $d',
              excludeSemantics: true,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: trained.contains(d) ? Theme.of(context).colorScheme.primary : null),
                child: Text('$d',
                    style: TextStyle(color: trained.contains(d) ? Colors.black : null)),
              ),
            ),
        ],
      ),
    ]);
  }
}

/// Every dropdown in the app: > when closed, v when open.
class ChevronTile extends StatefulWidget {
  const ChevronTile({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  State<ChevronTile> createState() => _ChevronTileState();
}

class _ChevronTileState extends State<ChevronTile> {
  bool open = false;

  @override
  Widget build(BuildContext context) => ExpansionTile(
        title: Text(widget.title),
        trailing: Icon(open ? Icons.expand_more : Icons.chevron_right),
        onExpansionChanged: (v) => setState(() => open = v),
        children: widget.children,
      );
}

Future<bool> confirm(BuildContext context, String question) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    ) ??
    false;
