import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../content.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final s = Store.I;
  late int year, month;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    year = n.year;
    month = n.month;
  }

  @override
  Widget build(BuildContext context) {
    final rel = s.list('relapses'), urg = s.list('urges'), chk = s.list('checkins');
    final resisted = urg.where((u) => u['resisted'] == true).length;
    final map = s.statusMap();
    final today = dayStart(nowMs());
    var clean30 = 0;
    for (var i = 0; i < 30; i++) {
      final d = DateTime.fromMillisecondsSinceEpoch(today).subtract(Duration(days: i));
      if (map.get(DateTime(d.year, d.month, d.day).millisecondsSinceEpoch) == DayStatus.clean) clean30++;
    }
    final hoursSaved = (s.streakMs / kHour * (s.intv('dailyMinutes', 45) / 60 / 24)).round();

    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
      h1('Progress'),
      const SizedBox(height: 14),
      _grid([
        _stat('🔥', 'Current streak', fmtDur(s.streakMs), C.mint),
        _stat('🏆', 'Best streak', fmtDur(s.bestMs), C.gold),
        _stat('↺', 'Relapses', '${rel.length}', C.danger),
        _stat('💪', 'Urges resisted', '$resisted/${urg.length}', C.accent),
        _stat('📅', 'Clean days (30d)', '$clean30/30', C.mint),
        _stat('⏳', 'Hours won back', '~$hoursSaved h', C.text),
      ]),
      const SizedBox(height: 12),
      Box(
        child: Column(children: [
          Row(children: [
            IconButton(
              onPressed: () => setState(() {
                if (--month < 1) {
                  month = 12;
                  year--;
                }
              }),
              icon: const Icon(Icons.chevron_left, color: C.sub),
            ),
            Expanded(child: Center(child: h2('${monthNames[month - 1]} $year'))),
            IconButton(
              onPressed: () => setState(() {
                if (++month > 12) {
                  month = 1;
                  year++;
                }
              }),
              icon: const Icon(Icons.chevron_right, color: C.sub),
            ),
          ]),
          MonthGrid(year: year, month: month, map: map),
          const SizedBox(height: 8),
          const Legend(),
        ]),
      ),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2('Year in pixels · $year'),
          const SizedBox(height: 12),
          YearPixels(year: year, map: map),
        ]),
      ),
      _moodChart(chk),
      _triggers(),
      _insights(rel, chk),
      _badges(),
    ]);
  }

  Widget _grid(List<Widget> items) {
    return Column(children: [
      for (var i = 0; i < items.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(child: items[i]),
            const SizedBox(width: 10),
            Expanded(child: i + 1 < items.length ? items[i + 1] : const SizedBox()),
          ]),
        ),
    ]);
  }

  Widget _stat(String e, String l, String v, Color c) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$e  $l', style: const TextStyle(color: C.sub, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(v, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: c)),
        ]),
      );

  Widget _moodChart(List<Map<String, dynamic>> chk) {
    final n = chk.length < 14 ? chk.length : 14;
    final items = chk.sublist(chk.length - n);
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        h2('Mood & urges'),
        const SizedBox(height: 4),
        if (n < 2)
          sub('Do a daily check-in for a few days to see your trend here.')
        else ...[
          sub('Last $n check-ins'),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: LineChart(LineChartData(
              minY: 0,
              maxY: 10,
              gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 2.5,
                  getDrawingHorizontalLine: (_) => const FlLine(color: C.dim, strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [for (var i = 0; i < n; i++) FlSpot(i.toDouble(), ((items[i]['mood'] as num?) ?? 3) * 2.0)],
                  isCurved: true,
                  color: C.mint,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(show: true, color: C.mint.withValues(alpha: .12)),
                ),
                LineChartBarData(
                  spots: [for (var i = 0; i < n; i++) FlSpot(i.toDouble(), ((items[i]['urge'] as num?) ?? 0).toDouble())],
                  isCurved: true,
                  color: C.danger,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                ),
              ],
            )),
          ),
          const SizedBox(height: 10),
          const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _Dot(C.mint, 'Mood'),
            SizedBox(width: 18),
            _Dot(C.danger, 'Urge level'),
          ]),
        ],
      ]),
    );
  }

  Widget _triggers() {
    final m = s.triggerCounts().entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxV = m.isEmpty ? 1 : m.first.value;
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        h2('Triggers'),
        const SizedBox(height: 6),
        if (m.isEmpty) sub('Log urges and relapses to see what sets you off.'),
        for (final e in m)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              SizedBox(width: 105, child: Text(e.key, style: const TextStyle(color: C.text, fontSize: 13))),
              Expanded(child: ProgressLine(e.value / maxV, color: C.accent)),
              const SizedBox(width: 10),
              Text('${e.value}', style: const TextStyle(color: C.sub, fontWeight: FontWeight.w700)),
            ]),
          ),
      ]),
    );
  }

  Widget _insights(List<Map<String, dynamic>> rel, List<Map<String, dynamic>> chk) {
    final lines = <String>[];
    final b = s.hourBuckets();
    final total = b.fold<int>(0, (a, c) => a + c);
    var hi = 0;
    for (var i = 1; i < 4; i++) {
      if (b[i] > b[hi]) hi = i;
    }
    if (total >= 3) {
      lines.add('🕒  Most of your urges and slips happen in the ${const ['late night (12-6 AM)', 'morning', 'afternoon', 'evening'][hi]}. Plan something for that time.');
    }
    final t = s.triggerCounts().entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (t.isNotEmpty) lines.add('🎯  Your top trigger is ${t.first.key.toLowerCase()}.');
    if (chk.isNotEmpty) {
      final last = chk.sublist(chk.length > 7 ? chk.length - 7 : 0);
      final avg = last.map((c) => (c['mood'] as num?) ?? 3).reduce((a, b) => a + b) / last.length;
      lines.add('🙂  Average mood over your last ${last.length} check-ins: ${moods[(avg.round() - 1).clamp(0, 4)]} ${moodNames[(avg.round() - 1).clamp(0, 4)]}.');
      final cleanDays = chk.where((c) => c['clean'] != false).toList();
      final slipDays = chk.where((c) => c['clean'] == false).toList();
      if (cleanDays.isNotEmpty && slipDays.isNotEmpty) {
        double avgU(List<Map<String, dynamic>> l) => l.map((c) => (c['urge'] as num?) ?? 0).reduce((a, b) => a + b) / l.length;
        lines.add('📊  Urge level on clean days: ${avgU(cleanDays).toStringAsFixed(1)}, on slip days: ${avgU(slipDays).toStringAsFixed(1)}. Act early when urges climb.');
      }
    }
    if (rel.isNotEmpty) {
      final avg = rel.map((r) => (r['ms'] as num).toInt()).reduce((a, b) => a + b) ~/ rel.length;
      lines.add("📏  Your average streak before a relapse is ${fmtDur(avg)}. Beat it and you're in new territory.");
    }
    final panics = s.intv('panicCount');
    if (panics > 0) lines.add('🆘  You have used the panic button $panics ${panics == 1 ? 'time' : 'times'}.');
    if (lines.isEmpty) lines.add('Log urges and check-ins to unlock personal insights.');
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        h2('Insights'),
        for (final l in lines)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(l, style: const TextStyle(color: C.text, fontSize: 14, height: 1.4))),
      ]),
    );
  }

  Widget _badges() {
    final best = s.bestMs;
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        h2('Badges'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: .95,
          children: [
            for (var i = 0; i < milestones.length; i++)
              Builder(builder: (_) {
                final on = best >= milestones[i] * kDay;
                return Container(
                  decoration: BoxDecoration(
                    color: on ? const Color(0xFF2D2560) : C.bg,
                    borderRadius: BorderRadius.circular(16),
                    border: on ? Border.all(color: C.accent.withValues(alpha: .6)) : null,
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Opacity(opacity: on ? 1 : .35, child: Text(on ? milestoneIcons[i] : '🔒', style: const TextStyle(fontSize: 26))),
                    const SizedBox(height: 4),
                    Text(milestoneNames[i], textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? C.text : C.sub)),
                    Text('${milestones[i]} ${milestones[i] == 1 ? 'day' : 'days'}', style: const TextStyle(fontSize: 11, color: C.sub)),
                  ]),
                );
              }),
          ],
        ),
      ]),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color c;
  final String t;
  const _Dot(this.c, this.t);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(color: C.sub, fontSize: 12)),
      ]);
}
