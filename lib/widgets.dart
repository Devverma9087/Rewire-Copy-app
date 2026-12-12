import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'store.dart';
import 'ui.dart';

// ------------------------------------------------------------------ streak ring
class RingPainter extends CustomPainter {
  final double progress;
  RingPainter(this.progress);

  @override
  void paint(Canvas c, Size s) {
    final sw = 14.0;
    final center = s.center(Offset.zero);
    final r = min(s.width, s.height) / 2 - sw;
    final rect = Rect.fromCircle(center: center, radius: r);
    c.drawCircle(center, r, Paint()..style = PaintingStyle.stroke..strokeWidth = sw..color = C.dim);
    final sweep = max(0.02, 2 * pi * progress.clamp(0, 1));
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(colors: [C.accent, C.mint, C.accent], transform: GradientRotation(-pi / 2)).createShader(rect);
    c.drawArc(rect, -pi / 2, sweep, false, p);
    // glow dot at the end
    final a = -pi / 2 + sweep;
    final dot = center + Offset(cos(a), sin(a)) * r;
    c.drawCircle(dot, sw * 0.9, Paint()..color = C.mint.withValues(alpha: 0.25));
    c.drawCircle(dot, sw * 0.45, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(RingPainter o) => o.progress != progress;
}

// ------------------------------------------------------------------ tree
class TreePainter extends CustomPainter {
  final int days;
  TreePainter(this.days);

  static int levelFor(int days) => days < 1 ? 1 : min(8, 2 + (log(days + 1) / ln2).floor());

  late Random _r;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    if (days >= 7) {
      c.drawCircle(Offset(w * .83, h * .2), 32, Paint()..color = C.gold.withValues(alpha: .18));
      c.drawCircle(Offset(w * .83, h * .2), 18, Paint()..color = C.gold);
    } else {
      final sp = Paint()..color = Colors.white.withValues(alpha: .5);
      final r = Random(3);
      for (var i = 0; i < 14; i++) {
        c.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h * .5), r.nextDouble() * 1.6 + .4, sp);
      }
    }
    final gy = h - 16;
    c.drawOval(Rect.fromLTRB(w * .12, gy - 10, w * .88, gy + 12), Paint()..color = const Color(0xFF1F3A33));
    final growth = min(1.0, (days + 1) / 60);
    _r = Random(7);
    _branch(c, Offset(w / 2, gy), -pi / 2, h * (.16 + .16 * growth), levelFor(days), 3 + 8 * growth);
  }

  void _branch(Canvas c, Offset o, double ang, double len, int depth, double thick) {
    final e = o + Offset(cos(ang), sin(ang)) * len;
    c.drawLine(o, e, Paint()..color = const Color(0xFF9B6B43)..strokeWidth = max(1.5, thick)..strokeCap = StrokeCap.round);
    if (depth <= 0) {
      final rr = 5.0 + _r.nextInt(4);
      final flower = days >= 30 && _r.nextDouble() < .22;
      const greens = [Color(0xFF22D3A6), Color(0xFF3BB273), Color(0xFF7EE081), Color(0xFF1FAE8C)];
      final col = flower ? const Color(0xFFFF8FB1) : greens[_r.nextInt(4)];
      if (days >= 2) c.drawCircle(e, rr, Paint()..color = col);
      return;
    }
    final spread = (18 + _r.nextInt(14)) * pi / 180;
    final l1 = len * (.7 + _r.nextDouble() * .1), l2 = len * (.7 + _r.nextDouble() * .1);
    _branch(c, e, ang - spread, l1, depth - 1, thick * .7);
    _branch(c, e, ang + spread, l2, depth - 1, thick * .7);
  }

  @override
  bool shouldRepaint(TreePainter o) => o.days != days;
}

class TreeView extends StatelessWidget {
  final int days;
  final double height;
  const TreeView(this.days, {super.key, this.height = 230});
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: TreePainter(days)));
}

// ------------------------------------------------------------------ breathing
class BreathingCircle extends StatefulWidget {
  final ValueChanged<int>? onCycle;
  const BreathingCircle({super.key, this.onCycle});
  @override
  State<BreathingCircle> createState() => _BreathingCircleState();
}

class _BreathingCircleState extends State<BreathingCircle> with SingleTickerProviderStateMixin {
  late final Ticker _t;
  Duration _e = Duration.zero;
  int _cycles = 0;
  static const inMs = 4000, holdMs = 4000, outMs = 6000, cyc = inMs + holdMs + outMs;

  @override
  void initState() {
    super.initState();
    _t = createTicker((d) {
      final c = d.inMilliseconds ~/ cyc;
      if (c != _cycles) {
        _cycles = c;
        widget.onCycle?.call(c);
      }
      setState(() => _e = d);
    })..start();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _e.inMilliseconds % cyc;
    double s;
    String txt;
    if (t < inMs) {
      s = t / inMs;
      txt = 'Breathe in';
    } else if (t < inMs + holdMs) {
      s = 1;
      txt = 'Hold';
    } else {
      s = 1 - (t - inMs - holdMs) / outMs;
      txt = 'Breathe out';
    }
    s = 0.5 - 0.5 * cos(pi * s);
    return SizedBox(
      height: 280,
      child: LayoutBuilder(builder: (c, box) {
        final maxR = min(box.maxWidth, 250.0) / 2;
        final r = maxR * (0.45 + 0.55 * s);
        return Column(children: [
          Expanded(
            child: Center(
              child: Container(
                width: r * 2.3,
                height: r * 2.3,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: C.accent.withValues(alpha: .15)),
                child: Container(
                  width: r * 2,
                  height: r * 2,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [C.mint, C.accent])),
                  child: Text(txt, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
              ),
            ),
          ),
          sub('Breaths completed: $_cycles'),
        ]);
      }),
    );
  }
}

Color statusColor(DayStatus s) {
  switch (s) {
    case DayStatus.clean: return C.mint;
    case DayStatus.slip: return C.warn;
    case DayStatus.relapse: return C.danger;
    case DayStatus.future: return Colors.transparent;
    case DayStatus.none: return C.card2;
  }
}

// ------------------------------------------------------------------ month calendar
class MonthGrid extends StatelessWidget {
  final int year, month;
  final StatusMap map;
  const MonthGrid({super.key, required this.year, required this.month, required this.map});

  @override
  Widget build(BuildContext context) {
    final first = DateTime(year, month, 1);
    final off = first.weekday - 1;
    final days = DateTime(year, month + 1, 0).day;
    final today = dayStart(nowMs());
    final cells = <Widget>[
      for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
        Center(child: Text(d, style: const TextStyle(color: C.sub, fontSize: 11, fontWeight: FontWeight.w700))),
      for (var i = 0; i < off; i++) const SizedBox(),
      for (var d = 1; d <= days; d++)
        Builder(builder: (_) {
          final ds = DateTime(year, month, d).millisecondsSinceEpoch;
          final st = map.get(ds);
          return Container(
            margin: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor(st),
              border: ds == today ? Border.all(color: C.gold, width: 2) : null,
            ),
            alignment: Alignment.center,
            child: Text('$d',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: st == DayStatus.future ? C.sub : st == DayStatus.clean ? C.bg : C.text)),
          );
        }),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.05,
      children: cells,
    );
  }
}

// ------------------------------------------------------------------ year in pixels
class YearPixels extends StatelessWidget {
  final int year;
  final StatusMap map;
  const YearPixels({super.key, required this.year, required this.map});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (c, box) {
      final first = DateTime(year, 1, 1);
      final off = first.weekday - 1;
      final n = DateTime(year + 1, 1, 1).difference(first).inDays;
      final cols = (off + n + 6) ~/ 7;
      final cell = box.maxWidth / cols;
      return SizedBox(height: cell * 7, width: box.maxWidth, child: CustomPaint(painter: _YearPainter(year, map, off, n, cols)));
    });
  }
}

class _YearPainter extends CustomPainter {
  final int year, off, n, cols;
  final StatusMap map;
  _YearPainter(this.year, this.map, this.off, this.n, this.cols);

  @override
  void paint(Canvas c, Size s) {
    final cell = s.width / cols, g = cell * .16;
    final p = Paint();
    for (var i = 0; i < n; i++) {
      final ds = DateTime(year, 1, 1 + i).millisecondsSinceEpoch;
      final st = map.get(ds);
      p.color = st == DayStatus.future ? const Color(0xFF161B30) : statusColor(st);
      final col = (off + i) ~/ 7, row = (off + i) % 7;
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(col * cell + g / 2, row * cell + g / 2, cell - g, cell - g), Radius.circular(cell * .22)), p);
    }
  }

  @override
  bool shouldRepaint(_YearPainter o) => true;
}

class Legend extends StatelessWidget {
  const Legend({super.key});
  @override
  Widget build(BuildContext context) {
    const items = [['Clean', C.mint], ['Slip', C.warn], ['Relapse', C.danger], ['No data', C.card2]];
    return Wrap(alignment: WrapAlignment.center, spacing: 14, children: [
      for (final i in items)
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: i[1] as Color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(i[0] as String, style: const TextStyle(color: C.sub, fontSize: 12)),
        ]),
    ]);
  }
}
