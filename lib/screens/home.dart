import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../content.dart';
import '../sheets.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets.dart';
import 'panic.dart';
import 'plan.dart';
import 'tree.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final s = Store.I;
  Timer? _t;
  int view = 0; // 0 next badge, 1 best streak
  bool reasonsOpen = false;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final hr = DateTime.now().hour;
    return ListView(padding: EdgeInsets.fromLTRB(18, 16, 18, navPad(context)), children: [
      TopBar(hr < 12 ? 'Good morning' : hr < 17 ? 'Good afternoon' : 'Good evening', subtitle: 'Here is your streak 🔥'),
      const SizedBox(height: 22),
      Segments(options: const ['Next badge', 'Best streak'], selected: view, onChanged: (i) => setState(() => view = i)),
      const SizedBox(height: 18),
      _gauge(),
      const SizedBox(height: 18),
      _goalCard(),
      _panicButton(),
      const SizedBox(height: 18),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _action(s.pledgedToday ? Icons.check : Icons.handshake_outlined, s.pledgedToday ? 'Pledged' : 'Pledge', () => pledgeSheet(context), done: s.pledgedToday),
        _action(Icons.edit_note, 'Check-in', () => checkinSheet(context)),
        _action(Icons.waves, 'Log urge', () => urgeSheet(context)),
        _action(Icons.restart_alt, 'Relapse', () => relapseSheet(context)),
      ]),
      const SizedBox(height: 18),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          label("Today's thought"),
          const SizedBox(height: 8),
          Text(quotes[dayKey(nowMs()) % quotes.length], style: TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w300, color: C.text)),
        ]),
      ),
      _stats(),
      _riskCard(),
      _planCard(),
      _treeCard(),
      _reasonsCard(),
    ]);
  }

  // ------------------------------------------------------------ gauge
  Widget _gauge() {
    final ms = s.streakMs, days = ms ~/ kDay;
    final h = (ms % kDay) ~/ kHour, m = (ms % kHour) ~/ 60000, sec = (ms % 60000) ~/ 1000;
    final idx = milestones.indexWhere((x) => x > days);
    final prev = idx <= 0 ? 0 : milestones[idx - 1];

    int from = 0, to;
    String caption;
    if (view == 0) {
      if (idx < 0) {
        to = milestones.last;
        caption = 'Every badge unlocked. Legend.';
      } else {
        from = prev;
        to = milestones[idx];
        caption = '${milestoneIcons[idx]} ${milestoneNames[idx]} in ${fmtDur(to * kDay - ms)}';
      }
    } else {
      final best = s.bestMs;
      to = max(1, (best / kDay).ceil());
      caption = ms >= best ? 'This is your best streak so far' : '${fmtDur(best - ms)} left to beat your best';
    }
    final prog = view == 1 ? ms / max(1, s.bestMs) : (ms - from * kDay) / ((to - from) * kDay);
    final span = to - from;
    final labels = [for (var i = 0; i <= 4; i++) (i == 0 || i == 4 || span >= 4) ? '${(from + span * i / 4).round()}' : ''];

    return Column(children: [
      GaugeArc(
        value: prog.clamp(0.0, 1.0).toDouble(),
        labels: labels,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$days', style: TextStyle(fontSize: 66, fontWeight: FontWeight.w300, height: 1, letterSpacing: -2, color: C.text)),
          const SizedBox(height: 4),
          Text(days == 1 ? 'day clean' : 'days clean', style: TextStyle(color: C.sub, fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 12),
      Text('${two(h)}h  ${two(m)}m  ${two(sec)}s',
          style: TextStyle(color: C.text, fontSize: 17, fontWeight: FontWeight.w400, fontFeatures: const [FontFeature.tabularFigures()])),
      const SizedBox(height: 4),
      sub(caption, align: TextAlign.center),
    ]);
  }

  Widget _goalCard() {
    final ms = s.streakMs, total = s.goal * kDay;
    final reached = ms >= total;
    final left = 100 - (ms * 100 ~/ total).clamp(0, 100);
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: h2('${s.goal}-day goal')),
          Text(reached ? 'Reached 🎉' : '$left% left', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: reached ? C.mint : C.text)),
        ]),
        const SizedBox(height: 12),
        ProgressLine(ms / total),
        const SizedBox(height: 10),
        sub(reached ? 'Set a bigger goal in More.' : '${fmtDur(total - ms)} to go'),
      ]),
    );
  }

  Widget _panicButton() => Material(
        color: C.accent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _push(const PanicScreen()),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFD9474B), borderRadius: BorderRadius.circular(17)),
                child: const Text('SOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              Expanded(
                child: Text('Panic button', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: C.onAccent)),
              ),
              SizedBox(width: 48, child: Icon(Icons.arrow_forward, size: 20, color: C.onAccent)),
            ]),
          ),
        ),
      );

  Widget _action(IconData ic, String t, VoidCallback onTap, {bool done = false}) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(shape: BoxShape.circle, color: done ? C.mint : C.card, border: Border.all(color: done ? C.mint : C.line)),
                child: Icon(ic, size: 23, color: done ? C.onColor : C.text),
              ),
              const SizedBox(height: 7),
              Text(t, style: TextStyle(fontSize: 12.5, color: C.text)),
            ]),
          ),
        ),
      );

  // ------------------------------------------------------------ stat cards
  Widget _stats() {
    final map = s.statusMap();
    final clean = map.cleanInLast(30);
    final urges = s.list('urges');
    final won = urges.where((u) => u['resisted'] == true).length;
    final pct = urges.isEmpty ? 0 : (won * 100 / urges.length).round();
    final done = s.planDoneCount;
    final atBest = s.streakMs >= s.bestMs;
    return Column(children: [
      StatPair(
        StatCard('Clean days', '$clean', 'Out of the last 30 days',
            pill: clean >= 24 ? 'Strong' : clean >= 12 ? 'Building' : 'Early days', color: clean >= 24 ? C.mint : clean >= 12 ? C.warn : null,
            onTap: () => shellTab.value = 1),
        StatCard('Urges beaten', urges.isEmpty ? '0' : '$pct%', urges.isEmpty ? 'Log urges to see your rate' : '$won of ${urges.length} urges resisted',
            pill: urges.isEmpty ? null : pct >= 70 ? 'Strong' : pct >= 40 ? 'Building' : 'Needs care',
            color: pct >= 70 ? C.mint : pct >= 40 ? C.warn : C.danger,
            onTap: () => shellTab.value = 2),
      ),
      StatPair(
        StatCard('Best streak', '${s.bestMs ~/ kDay}d', atBest ? 'You are setting it right now' : 'Your longest run so far',
            pill: atBest ? 'Record' : null, color: C.mint, onTap: () => shellTab.value = 1),
        StatCard('Recovery plan', '$done/30', 'Daily tasks finished',
            pill: 'Day ${s.planDay.clamp(1, 30)}', onTap: () => _push(const PlanScreen())),
      ),
    ]);
  }

  Widget _riskCard() {
    final b = s.hourBuckets();
    final total = b.fold<int>(0, (a, c) => a + c);
    if (total < 3) return const SizedBox();
    var hi = 0;
    for (var i = 1; i < 4; i++) {
      if (b[i] > b[hi]) hi = i;
    }
    if (DateTime.now().hour ~/ 6 != hi) return const SizedBox();
    return Box(
      color: C.warn.withValues(alpha: .12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconBadge(Icons.schedule, color: C.warn),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            h2('High-risk time'),
            const SizedBox(height: 3),
            sub('Most of your urges happen around this time. Stay busy, keep your phone away, and use the panic button early.'),
          ]),
        ),
      ]),
    );
  }

  Widget _treeCard() {
    final d = s.streakDays;
    return Box(
      onTap: () => _push(const TreeScreen()),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: h2('Your tree')),
          Pill('Level ${TreePainter.levelFor(d)}', C.mint),
          const SizedBox(width: 10),
          const CornerArrow(),
        ]),
        const SizedBox(height: 4),
        sub(treeCaption(d)),
        TreeView(d, height: 200),
      ]),
    );
  }

  Widget _planCard() {
    final d = s.planDay;
    if (d > 30) {
      return Box(
        onTap: () => _push(const PlanScreen()),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2('30-day plan complete 🎉'),
          const SizedBox(height: 4),
          sub('Restart it any time from the plan screen.'),
        ]),
      );
    }
    final item = s.plan[d - 1];
    final done = s.planDone(d);
    return Box(
      onTap: () => _push(const PlanScreen()),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: label("Today's task, day $d of 30")), const CornerArrow()]),
        const SizedBox(height: 4),
        Text(item[0], style: TextStyle(fontSize: 21, fontWeight: FontWeight.w400, color: C.text)),
        const SizedBox(height: 6),
        sub(item[1]),
        const SizedBox(height: 16),
        ProgressLine(s.planDoneCount / 30),
        const SizedBox(height: 16),
        Btn(done ? 'Done' : 'Mark as done', small: true, icon: done ? Icons.check : null, color: done ? C.mint : C.accent, onTap: () => s.togglePlan(d)),
      ]),
    );
  }

  Widget _reasonsCard() {
    final rs = s.strings('reasons');
    final header = Row(children: [
      IconBadge(Icons.favorite_border, color: C.danger),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2("Why I'm quitting"),
          const SizedBox(height: 2),
          sub(reasonsOpen ? 'Tap to close' : rs.isEmpty ? 'Tap to add your reasons' : '${rs.length} ${rs.length == 1 ? 'reason' : 'reasons'}, tap to open', size: 13),
        ]),
      ),
      Icon(reasonsOpen ? Icons.expand_less : Icons.expand_more, color: C.text),
    ]);
    return Box(
      onTap: () => setState(() => reasonsOpen = !reasonsOpen),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: !reasonsOpen ? [header] : [
        header,
        if (rs.isEmpty) ...[
          const SizedBox(height: 8),
          sub('Add the reasons that matter to you. They show up when you press the panic button.'),
        ],
        for (var i = 0; i < rs.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              const CheckDot(size: 24),
              const SizedBox(width: 12),
              Expanded(child: Text(rs[i], style: TextStyle(fontSize: 15, height: 1.35, color: C.text))),
              IconButton(
                tooltip: 'Remove',
                onPressed: () => s.saveStrings('reasons', s.strings('reasons')..removeAt(i)),
                icon: Icon(Icons.close, size: 18, color: C.sub),
              ),
            ]),
          ),
        const SizedBox(height: 14),
        Btn('Add a reason', small: true, icon: Icons.add, onTap: () async {
          final t = await promptText(context, 'Add a reason', hint: 'e.g. To be present with the people I love');
          if (t != null && t.isNotEmpty) await s.saveStrings('reasons', s.strings('reasons')..add(t));
        }),
      ]),
    );
  }
}

String treeCaption(int d) => d < 1
    ? 'A seed is planted. Stay clean and it will grow.'
    : d < 7
        ? 'A young sapling. Keep watering it with clean days.'
        : d < 30
            ? 'Branches are spreading. Roots are getting deeper.'
            : d < 90
                ? "Your tree is blooming. Look how far you've come."
                : 'A mighty tree. This is who you are now.';
