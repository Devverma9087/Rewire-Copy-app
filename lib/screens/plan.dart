import 'package:flutter/material.dart';

import '../store.dart';
import '../ui.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    return AppPage(
      title: 'Recovery plan',
      trailing: CircleBtn(
          Icons.restart_alt,
          tip: 'Restart the plan',
          onTap: () async {
            if (await confirm(context, 'Restart the plan?', 'Day 1 will be today and all ticks are cleared.', ok: 'Restart')) {
              await s.restartPlan();
            }
          },
      ),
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
                    content: Text('You finished all 30 days of the plan. That takes real commitment. Set a bigger goal and keep going.',
                        style: TextStyle(color: C.sub, height: 1.4)),
                    actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Thanks'))],
                  ),
                );
              }
            });
          }
          return ListView(padding: const EdgeInsets.all(18), children: [
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                label(day <= 30 ? 'Day $day of 30' : 'Plan finished'),
                const SizedBox(height: 6),
                Text('$done of 30 tasks done', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: C.text)),
                const SizedBox(height: 12),
                ProgressLine(done / 30, height: 24),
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
      color: C.card,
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
            color: done ? C.mint : isToday ? C.accent : C.card2,
          ),
          child: done || locked
              ? Icon(done ? Icons.check : Icons.lock_outline, size: done ? 19 : 15, color: done ? C.onColor : C.sub)
              : Text('$d', style: TextStyle(fontWeight: FontWeight.w500, color: isToday ? C.onAccent : C.text, fontSize: 14)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Day $d · ${item[0]}', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: locked ? C.sub : C.text)),
            if (!locked) ...[const SizedBox(height: 4), sub(item[1])],
          ]),
        ),
      ]),
    );
  }
}
