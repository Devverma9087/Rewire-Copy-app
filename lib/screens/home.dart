import 'dart:async';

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

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hr = now.hour;
    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${dayNames[now.weekday - 1]}, ${now.day} ${monthNames[now.month - 1]}', style: const TextStyle(color: C.sub, fontSize: 13)),
            const SizedBox(height: 2),
            h1(hr < 12 ? 'Good morning' : hr < 17 ? 'Good afternoon' : 'Good evening'),
          ]),
        ),
        _pledgeBadge(),
      ]),
      const SizedBox(height: 14),
      _streakCard(),
      _panicButton(),
      Row(children: [
        _tile(s.pledgedToday ? '✅' : '🤝', s.pledgedToday ? 'Pledged' : 'Pledge', () => pledgeSheet(context)),
        _tile('📝', 'Check-in', () => checkinSheet(context)),
        _tile('🌊', 'Log urge', () => urgeSheet(context)),
        _tile('↺', 'Relapse', () => relapseSheet(context)),
      ]),
      const SizedBox(height: 12),
      _riskCard(),
      _treeCard(),
      _planCard(),
      _reasonsCard(),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          label("💬  Today's thought"),
          const SizedBox(height: 8),
          Text(quotes[dayKey(nowMs()) % quotes.length], style: const TextStyle(fontSize: 16.5, height: 1.4, color: C.text)),
        ]),
      ),
    ]);
  }

  Widget _pledgeBadge() {
    return GestureDetector(
      onTap: () => pledgeSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: s.pledgedToday ? C.mint.withValues(alpha: .15) : C.card, borderRadius: BorderRadius.circular(20)),
        child: Text(s.pledgedToday ? '✓ Pledged' : '🔥 ${s.streakDays}d',
            style: TextStyle(fontWeight: FontWeight.w700, color: s.pledgedToday ? C.mint : C.gold)),
      ),
    );
  }

  Widget _streakCard() {
    final ms = s.streakMs, days = ms ~/ kDay;
    final h = (ms % kDay) ~/ kHour, m = (ms % kHour) ~/ 60000, sec = (ms % 60000) ~/ 1000;
    int prev = 0, idx = -1;
    for (var i = 0; i < milestones.length; i++) {
      if (milestones[i] > days) {
        idx = i;
        break;
      }
      prev = milestones[i];
    }
    final next = idx < 0 ? null : milestones[idx];
    final prog = next == null ? 1.0 : (ms - prev * kDay) / ((next - prev) * kDay);
    final g = (ms / (s.goal * kDay)).clamp(0.0, 1.0);
    return Box(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(children: [
        SizedBox(
          height: 240,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: CustomPaint(painter: RingPainter(prog))),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$days', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, height: 1, color: C.text)),
              Text(days == 1 ? 'DAY CLEAN' : 'DAYS CLEAN', style: const TextStyle(color: C.sub, fontWeight: FontWeight.w700, letterSpacing: 1.5, fontSize: 12)),
              const SizedBox(height: 10),
              Text('${two(h)}h  ${two(m)}m  ${two(sec)}s',
                  style: const TextStyle(color: C.mint, fontSize: 16, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Text(next == null ? 'Every badge unlocked. Legend.' : 'Next badge: ${milestoneIcons[idx]} ${milestoneNames[idx]} · in ${fmtDur(next * kDay - ms)}',
            style: const TextStyle(color: C.sub, fontSize: 13.5)),
        const SizedBox(height: 14),
        Row(children: [
          label('Goal: ${s.goal} days'),
          const Spacer(),
          Text('${(g * 100).toStringAsFixed(1)}%', style: const TextStyle(color: C.mint, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
        const SizedBox(height: 6),
        ProgressLine(g),
      ]),
    );
  }

  Widget _panicButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [C.danger, Color(0xFFFF8A4C)]),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: C.danger.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PanicScreen())),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text('🆘   PANIC BUTTON', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.white))),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(String e, String t, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Box(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(vertical: 14),
          onTap: onTap,
          child: Column(children: [
            Text(e, style: const TextStyle(fontSize: 22, color: C.text)),
            const SizedBox(height: 4),
            Text(t, style: const TextStyle(fontSize: 12, color: C.sub, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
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
      child: Row(children: [
        const Text('⚠️', style: TextStyle(fontSize: 26)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('High-risk time', style: TextStyle(fontWeight: FontWeight.w800, color: C.warn)),
            const SizedBox(height: 2),
            sub('Most of your urges happen around this time. Stay busy, keep your phone away, and use the panic button early.'),
          ]),
        ),
      ]),
    );
  }

  Widget _treeCard() {
    final d = s.streakDays;
    return Box(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TreeScreen())),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: h2('Your tree')),
          Text('Level ${TreePainter.levelFor(d)}  ›', style: const TextStyle(color: C.mint, fontWeight: FontWeight.w700)),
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
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlanScreen())),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2('30-day plan complete 🎉'),
          sub('Restart it any time from the plan screen.'),
        ]),
      );
    }
    final item = s.plan[d - 1];
    final done = s.planDone(d);
    return Box(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlanScreen())),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        label('Today · Day $d of 30', color: C.accent),
        const SizedBox(height: 6),
        Text(item[0], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.text)),
        const SizedBox(height: 4),
        sub(item[1]),
        const SizedBox(height: 12),
        Row(children: [
          Btn(done ? '✓ Done' : 'Mark as done', small: true, color: done ? C.mint : C.card2, fg: done ? C.bg : C.text,
              onTap: () => s.togglePlan(d)),
          const Spacer(),
          const Text('Full plan ›', style: TextStyle(color: C.sub, fontWeight: FontWeight.w600)),
        ]),
      ]),
    );
  }

  Widget _reasonsCard() {
    final rs = s.strings('reasons');
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: h2("Why I'm quitting")),
          Btn('+ Add', small: true, onTap: () async {
            final t = await promptText(context, 'Add a reason', hint: 'e.g. To be present with the people I love');
            if (t != null && t.isNotEmpty) await s.saveStrings('reasons', s.strings('reasons')..add(t));
          }),
        ]),
        if (rs.isEmpty) ...[
          const SizedBox(height: 8),
          sub('Add the reasons that matter to you. They show up when you press the panic button.'),
        ],
        for (var i = 0; i < rs.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              const Text('•  ', style: TextStyle(color: C.mint, fontSize: 16)),
              Expanded(child: Text(rs[i], style: const TextStyle(fontSize: 15, color: C.text))),
              GestureDetector(
                onTap: () => s.saveStrings('reasons', s.strings('reasons')..removeAt(i)),
                child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 18, color: C.sub)),
              ),
            ]),
          ),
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
