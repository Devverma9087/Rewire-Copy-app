import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../store.dart';
import '../ui.dart';

class GameHub extends StatelessWidget {
  const GameHub({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.I;
    Widget card(String e, String t, String d, String best, Widget page) => Box(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
          child: Row(children: [
            Text(e, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: C.text)),
                const SizedBox(height: 2),
                sub(d),
                if (best.isNotEmpty) ...[const SizedBox(height: 4), Text(best, style: const TextStyle(color: C.gold, fontSize: 12, fontWeight: FontWeight.w700))],
              ]),
            ),
            const Icon(Icons.chevron_right, color: C.sub),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Distraction games')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(18), children: [
          sub('Give your brain something else to chew on. Most urges are gone by the time you finish a game or two.'),
          const SizedBox(height: 16),
          card('🧠', 'Memory Flip', 'Find all 8 pairs in as few moves as you can.',
              s.intv('bestMemory') > 0 ? 'Best: ${s.intv('bestMemory')} moves' : '', const MemoryGame()),
          card('➗', 'Rapid Math', 'Answer as many sums as you can in 60 seconds.',
              s.intv('bestMath') > 0 ? 'Best: ${s.intv('bestMath')} points' : '', const MathGame()),
          card('⚡', 'Reaction Tap', 'Tap the dot the moment it appears. 10 rounds.',
              s.intv('bestReaction') > 0 ? 'Best average: ${s.intv('bestReaction')} ms' : '', const ReactionGame()),
          card('🛸', 'Survival Dodge', 'Drag your ship and dodge the falling blocks.',
              s.intv('bestDodge') > 0 ? 'Best: ${(s.intv('bestDodge') / 10).toStringAsFixed(1)} s' : '', const DodgeGame()),
        ]),
      ),
    );
  }
}

Future<void> _saveBest(String k, int v, {bool lowerIsBetter = false}) async {
  final s = Store.I, old = s.intv(k);
  if (old == 0 || (lowerIsBetter ? v < old : v > old)) await s.setNum(k, v);
}

Widget _resultBar(BuildContext context, String text, VoidCallback again) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(children: [
        Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.gold)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Btn('Play again', onTap: again)),
          const SizedBox(width: 10),
          Expanded(child: Btn('Done', color: C.card2, onTap: () => Navigator.pop(context))),
        ]),
      ]),
    );

// ------------------------------------------------------------------ memory
class MemoryGame extends StatefulWidget {
  const MemoryGame({super.key});
  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> {
  static const icons = ['🌲', '⭐', '🔥', '🌊', '⚡', '🍀', '🌙', '🎯'];
  late List<String> deck;
  late List<bool> open, matched;
  int first = -1, moves = 0, pairs = 0;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    deck = [...icons, ...icons]..shuffle();
    open = List.filled(16, false);
    matched = List.filled(16, false);
    first = -1;
    moves = 0;
    pairs = 0;
    busy = false;
  }

  void _tap(int i) {
    if (busy || matched[i] || open[i]) return;
    setState(() => open[i] = true);
    if (first < 0) {
      first = i;
      return;
    }
    moves++;
    final a = first;
    first = -1;
    if (deck[a] == deck[i]) {
      setState(() {
        matched[a] = matched[i] = true;
        pairs++;
      });
      if (pairs == 8) _saveBest('bestMemory', moves, lowerIsBetter: true);
    } else {
      busy = true;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          open[a] = open[i] = false;
          busy = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Memory Flip')),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Text('Moves: $moves   ·   Pairs: $pairs/8', style: const TextStyle(color: C.sub, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < 16; i++)
                GestureDetector(
                  onTap: () => _tap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: matched[i] ? const Color(0xFF1D5C50) : open[i] ? C.accent : C.card2,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(open[i] || matched[i] ? deck[i] : '?', style: TextStyle(fontSize: 30, color: open[i] ? null : C.sub)),
                  ),
                ),
            ],
          ),
          if (pairs == 8) _resultBar(context, 'Cleared in $moves moves 🎉', () => setState(_reset)),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ math
class MathGame extends StatefulWidget {
  const MathGame({super.key});
  @override
  State<MathGame> createState() => _MathGameState();
}

class _MathGameState extends State<MathGame> {
  final r = Random();
  int score = 0, answer = 0, left = 60;
  String q = '';
  List<int> opts = [];
  Timer? t;
  Color flash = C.text;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    score = 0;
    left = 60;
    _next();
    t?.cancel();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => left--);
      if (left <= 0) {
        t?.cancel();
        _saveBest('bestMath', score);
      }
    });
  }

  void _next() {
    final op = r.nextInt(3);
    int a, b;
    if (op == 0) {
      a = 5 + r.nextInt(60);
      b = 5 + r.nextInt(60);
      answer = a + b;
      q = '$a + $b';
    } else if (op == 1) {
      a = 20 + r.nextInt(80);
      b = 1 + r.nextInt(a);
      answer = a - b;
      q = '$a − $b';
    } else {
      a = 2 + r.nextInt(11);
      b = 2 + r.nextInt(11);
      answer = a * b;
      q = '$a × $b';
    }
    final s = <int>{answer};
    while (s.length < 4) {
      final d = answer + r.nextInt(21) - 10;
      if (d >= 0) s.add(d);
    }
    opts = s.toList()..shuffle(r);
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final over = left <= 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Rapid Math')),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Row(children: [
            Text('⏱ ${max(0, left)}s', style: const TextStyle(color: C.gold, fontWeight: FontWeight.w800, fontSize: 16)),
            const Spacer(),
            Text('Score: $score', style: const TextStyle(color: C.mint, fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
          const SizedBox(height: 40),
          Text(over ? 'Time!' : q, style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: flash)),
          const SizedBox(height: 40),
          if (!over)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.2,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final o in opts)
                  Btn('$o', color: C.card2, onTap: () {
                    setState(() {
                      final ok = o == answer;
                      if (ok) score++;
                      flash = ok ? C.mint : C.danger;
                      _next();
                    });
                  }),
              ],
            )
          else
            _resultBar(context, 'Score: $score', () => setState(_start)),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ reaction
class ReactionGame extends StatefulWidget {
  const ReactionGame({super.key});
  @override
  State<ReactionGame> createState() => _ReactionGameState();
}

class _ReactionGameState extends State<ReactionGame> {
  final r = Random();
  final times = <int>[];
  Offset? dot;
  DateTime? shownAt;
  Timer? t;
  String info = 'Wait for the dot, then tap it as fast as you can.';
  Size area = Size.zero;

  void _next() {
    setState(() => dot = null);
    t?.cancel();
    t = Timer(Duration(milliseconds: 600 + r.nextInt(1600)), () {
      if (!mounted) return;
      setState(() {
        dot = Offset(r.nextDouble() * max(1, area.width - 70), r.nextDouble() * max(1, area.height - 70));
        shownAt = DateTime.now();
      });
    });
  }

  void _hit() {
    final rt = DateTime.now().difference(shownAt!).inMilliseconds;
    times.add(rt);
    if (times.length >= 10) {
      final avg = times.reduce((a, b) => a + b) ~/ times.length;
      _saveBest('bestReaction', avg, lowerIsBetter: true);
      setState(() {
        dot = null;
        info = 'Average $avg ms · best ${times.reduce(min)} ms';
      });
    } else {
      info = 'Round ${times.length}/10: $rt ms';
      _next();
    }
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = times.length >= 10;
    return Scaffold(
      appBar: AppBar(title: const Text('Reaction Tap')),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Text(info, style: const TextStyle(color: C.sub, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(builder: (c, box) {
              if (area == Size.zero) {
                area = Size(box.maxWidth, box.maxHeight);
                WidgetsBinding.instance.addPostFrameCallback((_) => _next());
              }
              area = Size(box.maxWidth, box.maxHeight);
              return Container(
                decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(22)),
                child: Stack(children: [
                  if (dot != null)
                    Positioned(
                      left: dot!.dx,
                      top: dot!.dy,
                      child: GestureDetector(
                        onTapDown: (_) => _hit(),
                        child: Container(width: 70, height: 70, decoration: const BoxDecoration(shape: BoxShape.circle, color: C.mint)),
                      ),
                    ),
                ]),
              );
            }),
          ),
          if (done) _resultBar(context, 'Done!', () {
            times.clear();
            info = 'Wait for the dot, then tap it as fast as you can.';
            _next();
          }),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ survival dodge
class DodgeGame extends StatefulWidget {
  const DodgeGame({super.key});
  @override
  State<DodgeGame> createState() => _DodgeGameState();
}

class _Block {
  double x, y, w, h, v;
  _Block(this.x, this.y, this.w, this.h, this.v);
}

class _DodgeGameState extends State<DodgeGame> with SingleTickerProviderStateMixin {
  late final Ticker ticker;
  final r = Random();
  final blocks = <_Block>[];
  double px = 0.5; // 0..1
  Duration last = Duration.zero, alive = Duration.zero;
  bool over = false, started = false;
  double spawn = 0;
  Size size = Size.zero;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(_tick);
  }

  void _start() {
    blocks.clear();
    px = .5;
    alive = Duration.zero;
    last = Duration.zero;
    spawn = 0;
    over = false;
    started = true;
    ticker.stop();
    ticker.start();
  }

  void _tick(Duration d) {
    final dt = (d - last).inMicroseconds / 1e6;
    last = d;
    if (dt <= 0 || dt > .1 || size == Size.zero) return;
    alive += Duration(microseconds: (dt * 1e6).round());
    final secs = alive.inMilliseconds / 1000;
    spawn -= dt;
    if (spawn <= 0) {
      spawn = max(.25, .9 - secs * .02);
      final w = 30 + r.nextDouble() * 60;
      blocks.add(_Block(r.nextDouble() * (size.width - w), -40, w, 22, 180 + secs * 12 + r.nextDouble() * 80));
    }
    for (final b in blocks) {
      b.y += b.v * dt;
    }
    blocks.removeWhere((b) => b.y > size.height + 40);
    final ship = Rect.fromCenter(center: Offset(px * size.width, size.height - 40), width: 44, height: 30);
    for (final b in blocks) {
      if (Rect.fromLTWH(b.x, b.y, b.w, b.h).deflate(2).overlaps(ship.deflate(4))) {
        over = true;
        ticker.stop();
        _saveBest('bestDodge', (secs * 10).round());
        break;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secs = alive.inMilliseconds / 1000;
    return Scaffold(
      appBar: AppBar(title: const Text('Survival Dodge')),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Text('Survived: ${secs.toStringAsFixed(1)} s', style: const TextStyle(color: C.gold, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(builder: (c, box) {
              size = Size(box.maxWidth, box.maxHeight);
              return GestureDetector(
                onPanUpdate: (d) => setState(() => px = (px + d.delta.dx / size.width).clamp(0.05, 0.95)),
                onTapDown: (d) => setState(() => px = (d.localPosition.dx / size.width).clamp(0.05, 0.95)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    color: C.card,
                    child: Stack(children: [
                      Positioned.fill(child: CustomPaint(painter: _DodgePainter(blocks, px))),
                      if (!started || over)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(30),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(over ? 'Hit! ${secs.toStringAsFixed(1)} s' : 'Drag to move your ship',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.text)),
                              const SizedBox(height: 14),
                              Btn(over ? 'Play again' : 'Start', onTap: () => setState(_start)),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ]),
      ),
    );
  }
}

class _DodgePainter extends CustomPainter {
  final List<_Block> blocks;
  final double px;
  _DodgePainter(this.blocks, this.px);

  @override
  void paint(Canvas c, Size s) {
    final bp = Paint()..color = C.danger;
    for (final b in blocks) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x, b.y, b.w, b.h), const Radius.circular(6)), bp);
    }
    final x = px * s.width, y = s.height - 40;
    final path = Path()
      ..moveTo(x, y - 18)
      ..lineTo(x + 22, y + 14)
      ..lineTo(x, y + 6)
      ..lineTo(x - 22, y + 14)
      ..close();
    c.drawPath(path, Paint()..color = C.mint);
  }

  @override
  bool shouldRepaint(_DodgePainter o) => true;
}
