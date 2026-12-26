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
    final clean30 = map.cleanInLast(30);
    final hoursSaved = (s.streakMs / kHour * (s.intv('dailyMinutes', 45) / 60 / 24)).round();

    return ListView(padding: EdgeInsets.fromLTRB(18, 16, 18, navPad(context)), children: [
      const TopBar('Progress'),
      const SizedBox(height: 18),
      StatPair(
        StatCard('Current streak', fmtDur(s.streakMs), 'Since your last relapse'),
        StatCard('Best streak', fmtDur(s.bestMs), 'Your longest run'),
      ),
      StatPair(
        StatCard('Relapses', '${rel.length}', 'Logged so far'),
        StatCard('Hours won back', '~$hoursSaved', 'During this streak'),
      ),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          h2('Clean history'),
          const SizedBox(height: 4),
          sub('$clean30 of the last 30 days clean.'),
          const SizedBox(height: 16),
          MonthHistory(map: map, firstYear: map.firstYear),
        ]),
      ),
      _urgeRing(resisted, urg.length),
      Box(
        child: Column(children: [
          Row(children: [
            CircleBtn(
              Icons.chevron_left,
              size: 40,
              tip: 'Previous month',
              onTap: () => setState(() {
                if (--month < 1) {
                  month = 12;
                  year--;
                }
              }),
            ),
            Expanded(child: Center(child: h2('${monthNames[month - 1]} $year'))),
            CircleBtn(
              Icons.chevron_right,
              size: 40,
              tip: 'Next month',
              onTap: () => setState(() {
                if (++month > 12) {
                  month = 1;
                  year++;
                }
              }),
            ),
          ]),
          const SizedBox(height: 10),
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

  Widget _urgeRing(int won, int total) => Box(
        child: Row(children: [
          TickRing(
            value: total == 0 ? 0 : won / total,
            size: 132,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(total == 0 ? '0' : '${(won * 100 / total).round()}%', style: TextStyle(fontSize: 26, color: C.text)),
              sub('$won of $total', size: 12),
            ]),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              h2('Urges beaten'),
              const SizedBox(height: 6),
              sub(total == 0 ? 'Log urges when they hit, even the ones you beat.' : 'Most urges fade within 10 to 20 minutes. Every one you ride out counts.'),
            ]),
          ),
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
                  getDrawingHorizontalLine: (_) => FlLine(color: C.dim, strokeWidth: 1)),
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
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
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
              SizedBox(width: 105, child: Text(e.key, style: TextStyle(color: C.text, fontSize: 13))),
              Expanded(child: ProgressLine(e.value / maxV, color: C.warn)),
              const SizedBox(width: 10),
              Text('${e.value}', style: TextStyle(color: C.sub, fontWeight: FontWeight.w500)),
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
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(l, style: TextStyle(color: C.text, fontSize: 14, height: 1.4))),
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
          padding: EdgeInsets.zero,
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
                    color: on ? C.mint.withValues(alpha: .12) : C.card2,
                    borderRadius: BorderRadius.circular(20),
                    border: on ? Border.all(color: C.mint.withValues(alpha: .35)) : null,
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Opacity(opacity: on ? 1 : .35, child: Text(on ? milestoneIcons[i] : '🔒', style: const TextStyle(fontSize: 26))),
                    const SizedBox(height: 4),
                    Text(milestoneNames[i], textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: on ? C.text : C.sub)),
                    Text('${milestones[i]} ${milestones[i] == 1 ? 'day' : 'days'}', style: TextStyle(fontSize: 11, color: C.sub)),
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
        Text(t, style: TextStyle(color: C.sub, fontSize: 12)),
      ]);
}
