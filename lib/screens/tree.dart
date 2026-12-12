import 'dart:math';

import 'package:flutter/material.dart';

import '../store.dart';
import '../ui.dart';
import '../widgets.dart';
import 'home.dart';

class TreeScreen extends StatelessWidget {
  const TreeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = Store.I.streakDays;
    final lvl = TreePainter.levelFor(d);
    // days needed for the next level: level = 2 + floor(log2(days+1))
    final nextDays = lvl >= 8 ? null : lvl == 1 ? 1 : pow(2, lvl - 1).toInt() - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Your tree')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Box(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1B2347), Color(0xFF14243A)]),
          child: TreeView(d, height: 380),
        ),
        Center(child: h1('Level $lvl')),
        const SizedBox(height: 6),
        Center(child: sub(treeCaption(d), align: TextAlign.center)),
        const SizedBox(height: 18),
        if (nextDays != null && nextDays > d) ...[
          label('Next level at $nextDays days'),
          const SizedBox(height: 8),
          ProgressLine(d / nextDays),
          const SizedBox(height: 6),
          sub('${nextDays - d} more clean days to grow.'),
        ] else
          sub('Your tree is fully grown. Leaves and flowers keep coming as your streak grows.'),
        const SizedBox(height: 18),
        sub('Leaves appear after 2 days, the sun rises at 7 days, and flowers bloom after 30 days. A relapse takes the tree back to a seed, so protect it.'),
      ]),
    );
  }
}
