import 'package:flutter/material.dart';

import '../store.dart';
import '../ui.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    return Scaffold(
      appBar: AppBar(title: const Text('Recovery plan'), actions: [
        TextButton(
          onPressed: () async {
            if (await confirm(context, 'Restart the plan?', 'Day 1 will be today and all ticks are cleared.', ok: 'Restart')) {
              await s.restartPlan();
            }
          },
          child: const Text('Restart', style: TextStyle(color: C.sub)),
        ),
      ]),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final day = s.planDay, plan = s.plan;
          final done = s.planDoneCount;
          if (done == 30) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (s.intv('planCelebrated') != s.intv('planStart')) {
                s.setNum('planCelebrated', s.intv('planStart'));
                showDialog(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Plan complete! 🎉'),
                    content: const Text('You finished all 30 days of the plan. That takes real commitment. Set a bigger goal and keep going.',
                        style: TextStyle(color: C.sub, height: 1.4)),
                    actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Thanks'))],
                  ),
                );
              }
            });
          }
          return ListView(padding: const EdgeInsets.all(18), children: [
            Box(
              gradient: const LinearGradient(colors: [Color(0xFF3A2C8A), Color(0xFF1B3444)]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                label(day <= 30 ? 'Day $day of 30' : 'Plan finished', color: const Color(0xFFC9BEFF)),
                const SizedBox(height: 6),
                Text('$done of 30 tasks done', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.text)),
                const SizedBox(height: 12),
                ProgressLine(done / 30, color: C.mint),
                const SizedBox(height: 10),
                sub('Personalised from your assessment: top trigger ${s.str('mainTrigger', 'Boredom').toLowerCase()}, '
                    'danger time ${s.str('riskTime', 'late night').toLowerCase()}. Tap a day to tick it off.'),
              ]),
            ),
            for (var d = 1; d <= 30; d++)
              _DayRow(d: d, today: day, item: plan[d - 1], done: s.planDone(d)),
          ]);
        },
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  final int d, today;
  final List<String> item;
  final bool done;
  const _DayRow({required this.d, required this.today, required this.item, required this.done});

  @override
  Widget build(BuildContext context) {
    final locked = d > today;
    final isToday = d == today;
    return Box(
      color: isToday ? C.card2 : C.card,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      onTap: locked ? null : () => Store.I.togglePlan(d),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? C.mint : isToday ? C.accent : C.dim,
          ),
          child: Text(done ? '✓' : locked ? '🔒' : '$d',
              style: TextStyle(fontWeight: FontWeight.w800, color: done ? C.bg : C.text, fontSize: locked ? 13 : 14)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Day $d · ${item[0]}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: locked ? C.sub : C.text)),
            if (!locked) ...[const SizedBox(height: 4), sub(item[1])],
          ]),
        ),
      ]),
    );
  }
}
