import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets.dart';
import 'games.dart';
import 'mirror.dart';

/// Panic flow: Stop -> Breathe -> Understand -> Act -> Win.
class PanicScreen extends StatefulWidget {
  const PanicScreen({super.key});
  @override
  State<PanicScreen> createState() => _PanicScreenState();
}

class _PanicScreenState extends State<PanicScreen> {
  final s = Store.I;
  final pc = PageController();
  int step = 0, breaths = 0, feeling = -1;
  final rnd = Random();
  late final List<List<String>> acts;
  Timer? _enc;
  int encI = 0;

  static const titles = ['Stop', 'Breathe', 'Understand', 'Act', 'Win'];

  @override
  void initState() {
    super.initState();
    s.setNum('panicCount', s.intv('panicCount') + 1);
    acts = [...actions]..shuffle(rnd);
    encI = rnd.nextInt(encourage.length);
    _enc = Timer.periodic(const Duration(seconds: 7), (_) => setState(() => encI++));
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _enc?.cancel();
    pc.dispose();
    super.dispose();
  }

  void go(int i) {
    setState(() => step = i);
    pc.animateToPage(i, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D19),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: C.sub)),
              Expanded(
                child: Row(children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(color: i <= step ? C.danger : C.dim, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                ]),
              ),
              IconButton(
                tooltip: 'Games',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GameHub())),
                icon: const Icon(Icons.sports_esports_outlined, color: C.sub),
              ),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: pc,
              physics: const NeverScrollableScrollPhysics(),
              children: [_stop(), _breathe(), _understand(), _act(), _win()],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _page(List<Widget> children, {String? next, VoidCallback? onNext}) {
    return ListView(padding: const EdgeInsets.fromLTRB(22, 16, 22, 28), children: [
      label('Step ${step + 1} · ${titles[step]}', color: C.danger),
      const SizedBox(height: 10),
      ...children,
      if (next != null) ...[const SizedBox(height: 22), Btn(next, onTap: onNext)],
    ]);
  }

  Widget _stop() {
    final best = s.bestMs ~/ kDay;
    return _page([
      const Text('STOP.', style: TextStyle(fontSize: 54, fontWeight: FontWeight.w900, color: C.danger, height: 1)),
      const SizedBox(height: 10),
      const Text("Look at what you're about to throw away.", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.text)),
      const SizedBox(height: 22),
      Box(
        gradient: const LinearGradient(colors: [Color(0xFF2B1C3D), Color(0xFF1A2036)]),
        child: Row(children: [
          Expanded(child: _big('${s.streakDays}', 'days clean', C.mint)),
          Expanded(child: _big(fmtDur(s.streakMs), 'current streak', C.text)),
          Expanded(child: _big('$best', 'best (days)', C.gold)),
        ]),
      ),
      sub('An urge usually peaks and fades within 10 to 20 minutes. You only need to get through the next few.'),
      const SizedBox(height: 18),
      Btn('🪞  Look at yourself', color: C.card2, onTap: () {
        s.suppressLockUntil = nowMs() + 60000;
        Navigator.push(context, MaterialPageRoute(builder: (_) => const MirrorScreen()));
      }),
    ], next: "I'm stopping. Next", onNext: () => go(1));
  }

  Widget _big(String v, String l, Color c) => Column(children: [
        Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: c)),
        const SizedBox(height: 2),
        Text(l, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: C.sub)),
      ]);

  Widget _breathe() {
    return _page([
      h1('Breathe with the circle'),
      const SizedBox(height: 6),
      sub('Slow breathing calms your nervous system and takes the edge off the urge. Do at least 3 breaths.'),
      const SizedBox(height: 10),
      if (step == 1) BreathingCircle(onCycle: (c) => setState(() => breaths = c)) else const SizedBox(height: 280),
      const SizedBox(height: 10),
      Center(
        child: Text('“${encourage[encI % encourage.length]}”',
            textAlign: TextAlign.center, style: const TextStyle(color: C.gold, fontSize: 16, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600)),
      ),
    ], next: breaths >= 3 ? 'I feel calmer. Next' : 'Next (${3 - breaths} breaths to go)', onNext: () => go(2));
  }

  Widget _understand() {
    return _page([
      h1('What are you feeling right now?'),
      const SizedBox(height: 6),
      sub('Urges are usually a different need in disguise. Name it.'),
      const SizedBox(height: 16),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.05,
        children: [
          for (var i = 0; i < panicFeelings.length; i++)
            GestureDetector(
              onTap: () => setState(() => feeling = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(color: feeling == i ? C.accent : C.card, borderRadius: BorderRadius.circular(18)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(panicFeelings[i][0], style: const TextStyle(fontSize: 28)),
                  const SizedBox(height: 4),
                  Text(panicFeelings[i][1], textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: C.text, fontSize: 13)),
                ]),
              ),
            ),
        ],
      ),
      if (feeling >= 0) ...[
        const SizedBox(height: 16),
        Box(
          color: C.mint.withValues(alpha: .12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            label('What helps', color: C.mint),
            const SizedBox(height: 6),
            Text(panicFeelings[feeling][2], style: const TextStyle(fontSize: 15.5, height: 1.45, color: C.text)),
          ]),
        ),
      ],
    ], next: 'Next', onNext: () => go(3));
  }

  Widget _act() {
    final reasons = s.strings('reasons');
    return _page([
      h1('Now do something else'),
      const SizedBox(height: 14),
      if (reasons.isNotEmpty)
        Box(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            h2('Remember why'),
            for (final r in reasons)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('•  $r', style: const TextStyle(fontSize: 15, color: C.text))),
          ]),
        ),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2('Pick one and do it now'),
          for (final a in acts.take(4))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                Text(a[0], style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(child: Text(a[1], style: const TextStyle(fontSize: 15, color: C.text))),
              ]),
            ),
        ]),
      ),
      Btn('🎮  Distract me with a game', color: C.card2,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GameHub()))),
    ], next: 'Next', onNext: () => go(4));
  }

  Widget _win() {
    return _page([
      h1('Did the urge pass?'),
      const SizedBox(height: 6),
      sub('Every urge you beat rewires your brain a little more. Log it and count the win.'),
      const SizedBox(height: 22),
      Btn('✅  Yes, I beat it', color: C.mint, fg: C.bg, onTap: () async {
        await s.add('urges', {
          't': nowMs(), 'intensity': 7, 'trigger': feeling >= 0 ? _feelingTrigger(feeling) : 'Panic button', 'resisted': true,
          'note': 'Beat it with the panic button',
        });
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('🏆  That is a real win'),
            content: Text('Urge beaten and logged. Your streak lives on: ${fmtDur(s.streakMs)} and counting.',
                style: const TextStyle(color: C.sub, height: 1.4)),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Back to my day'))],
          ),
        );
        if (mounted) Navigator.pop(context);
      }),
      const SizedBox(height: 10),
      Btn('Still struggling. Start again', color: C.card2, onTap: () => go(1)),
      const SizedBox(height: 10),
      Btn('I slipped', outline: true, color: C.danger, onTap: () async {
        if (await confirm(context, 'Reset your streak?', "A slip doesn't erase your progress. Log it, learn from it, and start again right now.",
            ok: 'Reset streak', okColor: C.danger)) {
          await s.relapse(feeling >= 0 ? _feelingTrigger(feeling) : 'Other', 'Logged from the panic screen');
          if (mounted) Navigator.pop(context);
        }
      }),
    ]);
  }

  String _feelingTrigger(int f) => const ['Boredom', 'Stress', 'Loneliness', 'Tired', 'Other', 'Sadness'][f];
}
