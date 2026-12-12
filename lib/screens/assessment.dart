import 'package:flutter/material.dart';

import '../content.dart';
import '../native.dart';
import '../store.dart';
import '../ui.dart';

/// Welcome -> questions -> report -> streak start -> reminders. Also used later to retake the assessment.
class AssessmentFlow extends StatefulWidget {
  final bool onboarding;
  final VoidCallback? onDone;
  const AssessmentFlow({super.key, this.onboarding = true, this.onDone});
  @override
  State<AssessmentFlow> createState() => _AssessmentFlowState();
}

class _AssessmentFlowState extends State<AssessmentFlow> {
  final s = Store.I;
  late int page; // -1 welcome, 0..n-1 questions, n report, n+1 start, n+2 reminders
  final answers = List<int>.filled(assessment.length, -1);
  bool startNow = true;
  DateTime picked = DateTime.now();

  int get n => assessment.length;

  @override
  void initState() {
    super.initState();
    page = widget.onboarding ? -1 : 0;
  }

  int get score {
    var t = 0;
    for (var i = 0; i < n; i++) {
      if (assessment[i].scored && answers[i] >= 0) t += answers[i];
    }
    return t;
  }

  Future<void> _saveResults() async {
    final lvl = levelFor(score);
    for (var i = 0; i < n; i++) {
      final q = assessment[i];
      if (q.saveAs != null && answers[i] >= 0) await s.setStr(q.saveAs!, q.options[answers[i]]);
    }
    await s.setNum('dailyMinutes', const [10, 35, 90, 150][answers[4].clamp(0, 3)]);
    await s.add('assessments', {'t': nowMs(), 'score': score, 'level': lvl.name});
    if (widget.onboarding) await s.setNum('goal', lvl.goal);
    final g = s.str('mainGoal');
    if (g.isNotEmpty) {
      final reasons = s.strings('reasons');
      final r = const {
        'Better focus': 'To get my focus and drive back',
        'Better relationships': 'To be fully present with the people I love',
        'More energy and confidence': 'To feel energetic and confident again',
        'Self-respect': 'To respect myself and keep my word to myself',
      }[g];
      if (r != null && !reasons.contains(r)) await s.saveStrings('reasons', reasons..add(r));
    }
  }

  Future<void> _finish() async {
    if (widget.onboarding) {
      await s.setStreakStart(startNow ? nowMs() : picked.millisecondsSinceEpoch);
      await s.restartPlan();
      await s.setFlag('onboarded', true);
      widget.onDone?.call();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (page < 0) {
      body = _welcome();
    } else if (page < n) {
      body = _question(page);
    } else if (page == n) {
      body = _report();
    } else if (page == n + 1) {
      body = _start();
    } else {
      body = _reminders();
    }
    return Scaffold(
      appBar: widget.onboarding ? null : AppBar(title: const Text('Self-assessment')),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(key: ValueKey(page), child: body),
        ),
      ),
    );
  }

  Widget _frame(List<Widget> children, {String? button, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: ListView(children: children)),
        if (button != null) Btn(button, onTap: onTap),
      ]),
    );
  }

  Widget _welcome() {
    return _frame([
      const SizedBox(height: 30),
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [C.accent, C.mint]), borderRadius: BorderRadius.circular(28)),
          child: const Center(child: Text('⛰️', style: TextStyle(fontSize: 46))),
        ),
      ),
      const SizedBox(height: 26),
      Center(child: h1('Welcome to Steadfast')),
      const SizedBox(height: 10),
      sub('Your private companion for quitting porn and taking your life back. Everything stays on this phone.', align: TextAlign.center, size: 15),
      const SizedBox(height: 30),
      for (final f in [
        ['⏱️', 'Track your streak to the second'],
        ['🆘', 'Panic button for tough moments'],
        ['🗺️', 'A 30-day plan built around you'],
        ['🛡️', 'Block adult sites on your whole phone'],
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            Text(f[0], style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 14),
            Expanded(child: Text(f[1], style: const TextStyle(fontSize: 15.5, color: C.text))),
          ]),
        ),
      const SizedBox(height: 10),
      sub("First, a quick 2-minute assessment so the plan fits you. Be honest, nobody else will see it.", align: TextAlign.center),
    ], button: 'Start assessment', onTap: () => setState(() => page = 0));
  }

  Widget _question(int i) {
    final q = assessment[i];
    return _frame([
      Row(children: [
        if (i > 0 || !widget.onboarding)
          IconButton(
            onPressed: () => i > 0 ? setState(() => page--) : Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: C.sub),
          ),
        Expanded(child: ProgressLine((i + 1) / n, color: C.accent, height: 6)),
        const SizedBox(width: 12),
        Text('${i + 1}/$n', style: const TextStyle(color: C.sub, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 30),
      Text(q.q, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.text, height: 1.3)),
      const SizedBox(height: 24),
      for (var o = 0; o < q.options.length; o++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Box(
            margin: EdgeInsets.zero,
            color: answers[i] == o ? C.accent : C.card,
            onTap: () {
              setState(() => answers[i] = o);
              Future.delayed(const Duration(milliseconds: 220), () {
                if (mounted && page == i) setState(() => page++);
              });
            },
            child: Text(q.options[o], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: C.text)),
          ),
        ),
    ]);
  }

  Widget _report() {
    final lvl = levelFor(score);
    final pct = score / 24;
    final color = pct < .3 ? C.mint : pct < .55 ? C.gold : pct < .8 ? C.warn : C.danger;
    final focus = <String>[];
    if (answers[5] >= 2) focus.add('Protect your sleep and work: phone out of the bedroom, fixed bedtime.');
    if (answers[6] >= 2) focus.add('Rebuild confidence: exercise, real-life connection, keeping promises to yourself.');
    if (answers[7] >= 2) focus.add('Find new ways to cope with stress, boredom and loneliness.');
    if (answers[3] >= 2) focus.add('Escalation is a sign of a strong habit. The blocker matters for you.');
    if (answers[2] >= 2) focus.add("You've tried before. This time, track everything and use the panic button early.");
    focus.add('Danger time: ${assessment[8].options[answers[8].clamp(0, 3)].toLowerCase()}. Have a plan for it.');
    return _frame([
      const SizedBox(height: 10),
      label('Your assessment'),
      const SizedBox(height: 8),
      Text('${lvl.name} dependency', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: color)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: ProgressLine(pct, color: color, height: 12)),
        const SizedBox(width: 12),
        Text('$score/24', style: const TextStyle(fontWeight: FontWeight.w800, color: C.text)),
      ]),
      const SizedBox(height: 18),
      Text(lvl.text, style: const TextStyle(fontSize: 15.5, height: 1.5, color: C.text)),
      const SizedBox(height: 22),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2('Your focus areas'),
          for (final f in focus)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('→  ', style: TextStyle(color: C.mint, fontWeight: FontWeight.w800)),
                Expanded(child: Text(f, style: const TextStyle(color: C.text, fontSize: 14.5, height: 1.35))),
              ]),
            ),
        ]),
      ),
      Box(
        color: C.accent.withValues(alpha: .15),
        child: Row(children: [
          const Text('🎯', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Recommended goal: ${lvl.goal} days', style: const TextStyle(fontWeight: FontWeight.w800, color: C.text, fontSize: 16)),
              const SizedBox(height: 2),
              sub('Your 30-day plan is tuned to your trigger and danger time.'),
            ]),
          ),
        ]),
      ),
      sub('This is a self-check, not a medical diagnosis. If you feel out of control or very low, talking to a counsellor helps.', size: 12),
    ], button: widget.onboarding ? 'Continue' : 'Save result', onTap: () async {
      await _saveResults();
      if (!widget.onboarding) {
        await _finish();
        return;
      }
      setState(() => page++);
    });
  }

  Widget _start() {
    return _frame([
      const SizedBox(height: 20),
      h1('When did your current streak start?'),
      const SizedBox(height: 10),
      sub("If you've already been clean for a while, pick the date of your last relapse."),
      const SizedBox(height: 24),
      Box(
        color: startNow ? C.accent : C.card,
        onTap: () => setState(() => startNow = true),
        child: const Text('🚀  Starting right now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.text)),
      ),
      Box(
        color: !startNow ? C.accent : C.card,
        onTap: () async {
          final d = await showDatePicker(context: context, firstDate: DateTime(2000), lastDate: DateTime.now(), initialDate: DateTime.now());
          if (d == null || !mounted) return;
          final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 12, minute: 0));
          var dt = DateTime(d.year, d.month, d.day, t?.hour ?? 0, t?.minute ?? 0);
          if (dt.isAfter(DateTime.now())) dt = DateTime.now();
          setState(() {
            startNow = false;
            picked = dt;
          });
        },
        child: Text(startNow ? '📅  Pick a date' : '📅  ${fmtDate(picked.millisecondsSinceEpoch)}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.text)),
      ),
    ], button: 'Continue', onTap: () => setState(() => page++));
  }

  Widget _reminders() {
    return _frame([
      const SizedBox(height: 40),
      const Center(child: Text('🔔', style: TextStyle(fontSize: 60))),
      const SizedBox(height: 20),
      Center(child: h1('Daily check-in reminder')),
      const SizedBox(height: 10),
      sub('A gentle reminder each evening at 9 PM to check in. People who check in daily stay clean longer. You can change the time in More.',
          align: TextAlign.center, size: 15),
      const SizedBox(height: 30),
      Btn('Turn on reminders', color: C.mint, fg: C.bg, onTap: () async {
        s.suppressLockUntil = nowMs() + 30000;
        await Native.requestNotifications();
        await s.setFlag('remOn', true);
        await Native.scheduleReminder();
        await _finish();
      }),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () async {
          await s.setFlag('remOn', false);
          await Native.scheduleReminder();
          await _finish();
        },
        child: const Text('Not now', style: TextStyle(color: C.sub)),
      ),
    ]);
  }
}
