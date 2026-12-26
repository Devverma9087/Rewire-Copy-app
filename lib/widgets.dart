import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'store.dart';
import 'ui.dart';

// ------------------------------------------------------------------ tree
class TreePainter extends CustomPainter {
  final int days;
  final bool dark = C.dark;
  TreePainter(this.days);

  static int levelFor(int days) => days < 1 ? 1 : min(8, 2 + (log(days + 1) / ln2).floor());

  late Random _r;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    if (days >= 7) {
      c.drawCircle(Offset(w * .83, h * .2), 32, Paint()..color = const Color(0x40F2C14E));
      c.drawCircle(Offset(w * .83, h * .2), 18, Paint()..color = const Color(0xFFF2C14E));
    } else {
      final sp = Paint()..color = C.text.withValues(alpha: C.dark ? .5 : .1);
      final r = Random(3);
      for (var i = 0; i < 14; i++) {
        c.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h * .5), r.nextDouble() * 1.6 + .4, sp);
      }
    }
    final gy = h - 16;
    c.drawOval(Rect.fromLTRB(w * .12, gy - 10, w * .88, gy + 12), Paint()..color = C.dark ? const Color(0xFF1F3A2A) : const Color(0xFFC4DEC8));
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
  bool shouldRepaint(TreePainter o) => o.days != days || o.dark != dark;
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
                decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2E9E57).withValues(alpha: .16)),
                child: Container(
                  width: r * 2,
                  height: r * 2,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFF3C9C62), Color(0xFF17663A)])),
                  child: Text(txt, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w400, color: Colors.white)),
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
        Center(child: Text(d, style: TextStyle(color: C.sub, fontSize: 11, fontWeight: FontWeight.w500))),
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
              border: ds == today ? Border.all(color: C.text, width: 2) : null,
            ),
            alignment: Alignment.center,
            child: Text('$d',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: st == DayStatus.future ? C.sub : st == DayStatus.none ? C.text : C.onColor)),
          );
        }),
    ];
    return GridView.count(
      padding: EdgeInsets.zero,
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
      p.color = st == DayStatus.future ? C.card2.withValues(alpha: .03) : statusColor(st);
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
    final items = [['Clean', C.mint], ['Slip', C.warn], ['Relapse', C.danger], ['No data', C.card2]];
    return Wrap(alignment: WrapAlignment.center, spacing: 14, children: [
      for (final i in items)
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: i[1] as Color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(i[0] as String, style: TextStyle(color: C.sub, fontSize: 12)),
        ]),
    ]);
  }
}

// ------------------------------------------------------------------ tick gauges
/// Half-circle gauge made of thin ticks, red on the left to green on the right.
class GaugeArc extends StatelessWidget {
  final double value;
  final List<String> labels;
  final Widget child;
  const GaugeArc({super.key, required this.value, required this.labels, required this.child});

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: AspectRatio(
            aspectRatio: 1.78,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, c) => CustomPaint(
                painter: _GaugePainter(v, labels, C.dim, C.sub, C.solid, C.text),
                child: Align(alignment: Alignment.bottomCenter, child: c),
              ),
              child: child,
            ),
          ),
        ),
      );
}

class _GaugePainter extends CustomPainter {
  final double v;
  final List<String> labels;
  final Color empty, sub, surface, text;
  _GaugePainter(this.v, this.labels, this.empty, this.sub, this.surface, this.text);

  void _text(Canvas c, String t, Offset center, Color col, {double size = 11.5}) {
    final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(fontSize: size, color: col)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height - 6);
    final r = min(s.width / 2 - 36, s.height - 30);
    final inner = r * .775;
    const n = 88;
    final p = Paint()..strokeWidth = 2.1;
    for (var i = 0; i < n; i++) {
      final t = i / (n - 1);
      final a = pi + pi * t;
      final d = Offset(cos(a), sin(a));
      p.color = t <= v ? ramp(t) : empty;
      c.drawLine(o + d * inner, o + d * r, p);
    }
    for (var i = 0; i < labels.length; i++) {
      if (labels[i].isEmpty) continue;
      final a = pi + pi * i / (labels.length - 1);
      _text(c, labels[i], o + Offset(cos(a), sin(a)) * (r + 18), sub);
    }
    // marker at the current position
    final a = pi + pi * v;
    final m = o + Offset(cos(a), sin(a)) * ((inner + r) / 2);
    c.drawCircle(m, 24, Paint()..color = ramp(v).withValues(alpha: .28)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: m, width: 42, height: 22), const Radius.circular(11));
    c.drawRRect(pill, Paint()..color = surface);
    _text(c, '${(v * 100).floor()}%', m, text, size: 11);
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.v != v || o.empty != empty || o.labels.join() != labels.join();
}

/// Full circle of ticks with something in the middle.
class TickRing extends StatelessWidget {
  final double value;
  final double size;
  final Color? color;
  final Widget child;
  const TickRing({super.key, required this.value, required this.child, this.size = 150, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _RingPainter(value.clamp(0.0, 1.0), color ?? C.mint, C.dim), child: Center(child: child)),
      );
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color, empty;
  _RingPainter(this.v, this.color, this.empty);

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2;
    const n = 84;
    final p = Paint()..strokeWidth = 2;
    for (var i = 0; i < n; i++) {
      final a = -pi / 2 + 2 * pi * i / n;
      final d = Offset(cos(a), sin(a));
      p.color = i / n < v ? color : empty;
      c.drawLine(o + d * (r * .86), o + d * r, p);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color || o.empty != empty;
}

/// The Rewire mark: a small tick gauge on a rounded square.
class RewireLogo extends StatelessWidget {
  final double size;
  const RewireLogo({super.key, this.size = 84});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: const Color(0xFF0B0B0C), borderRadius: BorderRadius.circular(size * .29), border: Border.all(color: C.line)),
        child: CustomPaint(painter: _LogoPainter()),
      );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final o = Offset(s.width / 2, s.height * .62);
    const n = 13;
    final p = Paint()
      ..strokeWidth = s.width * .032
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final a = pi + pi * i / (n - 1);
      final d = Offset(cos(a), sin(a)) * s.width;
      c.drawLine(o + d * .2, o + d * .32, p..color = ramp(i / (n - 1)));
    }
    c.drawCircle(o, s.width * .055, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_LogoPainter o) => false;
}

// ------------------------------------------------------------------ small pieces
/// Round tick / cross used in histories and lists.
class CheckDot extends StatelessWidget {
  final double size;
  final bool ok;
  const CheckDot({super.key, this.size = 22, this.ok = true});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? C.mint : C.danger.withValues(alpha: .25)),
        child: Icon(ok ? Icons.check : Icons.close, size: size * .6, color: ok ? C.onColor : C.danger),
      );
}

class CornerArrow extends StatelessWidget {
  const CornerArrow({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.line)),
        child: Icon(Icons.north_east, size: 14, color: C.text),
      );
}

class StatCard extends StatelessWidget {
  final String title, value, desc;
  final String? pill;
  final Color? color;
  final VoidCallback? onTap;
  const StatCard(this.title, this.value, this.desc, {super.key, this.pill, this.color, this.onTap});

  @override
  Widget build(BuildContext context) => Box(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(15, 12, 12, 15),
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 32,
            child: Row(children: [
              Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: C.text))),
              if (onTap != null) const CornerArrow(),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: TextStyle(fontSize: 27, height: 1.1, letterSpacing: -.6, fontWeight: FontWeight.w400, color: C.text)),
              ),
            ),
            if (pill != null) ...[const SizedBox(width: 6), Pill(pill!, color ?? C.accent)],
          ]),
          const SizedBox(height: 6),
          sub(desc, size: 12),
        ]),
      );
}

/// Two cards side by side with equal height.
class StatPair extends StatelessWidget {
  final Widget a, b;
  const StatPair(this.a, this.b, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]),
        ),
      );
}

/// One row per year, one dot per month.
class MonthHistory extends StatelessWidget {
  final StatusMap map;
  final int firstYear;
  const MonthHistory({super.key, required this.map, required this.firstYear});

  /// null = no data, true = fully clean, false = had a slip or relapse
  bool? _month(int y, int m) {
    final days = DateTime(y, m + 1, 0).day;
    bool? r;
    for (var d = 1; d <= days; d++) {
      final st = map.get(DateTime(y, m, d).millisecondsSinceEpoch);
      if (st == DayStatus.relapse || st == DayStatus.slip) return false;
      if (st == DayStatus.clean) r = true;
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    Widget cell(Widget w) => Expanded(child: Center(child: w));
    return LayoutBuilder(builder: (_, box) {
      final dot = min(24.0, (box.maxWidth - 38) / 12 - 3);
      return Column(children: [
        Row(children: [
          const SizedBox(width: 38),
          for (final m in monthNames) cell(Text(m[0], style: TextStyle(fontSize: 11.5, color: C.sub))),
        ]),
        for (var y = now; y >= max(firstYear, now - 4); y--)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Row(children: [
              SizedBox(width: 38, child: Text('$y', style: TextStyle(fontSize: 12, color: C.text))),
              for (var m = 1; m <= 12; m++)
                Builder(builder: (_) {
                  final r = _month(y, m);
                  return cell(r == null
                      ? Container(width: dot, height: dot, decoration: BoxDecoration(shape: BoxShape.circle, color: C.card2))
                      : CheckDot(size: dot, ok: r));
                }),
            ]),
          ),
      ]);
    });
  }
}
