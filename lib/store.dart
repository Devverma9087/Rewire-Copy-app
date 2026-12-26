import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';
import 'native.dart';

const int kDay = 86400000, kHour = 3600000;

enum DayStatus { none, clean, slip, relapse, future }

int nowMs() => DateTime.now().millisecondsSinceEpoch;

int dayStart(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
}

int dayKey(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return d.year * 10000 + d.month * 100 + d.day;
}

String fmtDur(int ms) {
  final d = ms ~/ kDay, h = (ms % kDay) ~/ kHour, m = (ms % kHour) ~/ 60000;
  if (d > 0) return '${d}d ${h}h';
  if (h > 0) return '${h}h ${m}m';
  return '${m}m';
}

/// All data lives in SharedPreferences on the phone. Native code reads the same file.
class Store extends ChangeNotifier {
  Store._();
  static final Store I = Store._();
  late SharedPreferences p;

  /// Set while the app itself opens a system screen (camera, permission, biometrics)
  /// so the PIN lock doesn't kick in.
  int suppressLockUntil = 0;

  Future<void> init() async {
    p = await SharedPreferences.getInstance();
    if (!p.containsKey('streakStart')) {
      final n = nowMs();
      await p.setInt('streakStart', n);
      await p.setInt('installed', n);
      await p.setInt('planStart', dayStart(n));
    }
  }

  void changed() => notifyListeners();

  // ---- simple values
  bool flag(String k, [bool def = false]) => p.getBool(k) ?? def;
  Future<void> setFlag(String k, bool v) async { await p.setBool(k, v); notifyListeners(); }
  int intv(String k, [int def = 0]) => p.getInt(k) ?? def;
  Future<void> setNum(String k, int v) async { await p.setInt(k, v); notifyListeners(); }
  String str(String k, [String def = '']) => p.getString(k) ?? def;
  Future<void> setStr(String k, String v) async { await p.setString(k, v); notifyListeners(); }

  // ---- JSON lists
  List<Map<String, dynamic>> list(String k) {
    try {
      return (jsonDecode(p.getString(k) ?? '[]') as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveList(String k, List<Map<String, dynamic>> l) async {
    await p.setString(k, jsonEncode(l));
    notifyListeners();
  }

  Future<void> add(String k, Map<String, dynamic> m) async {
    final l = list(k)..add(m);
    await saveList(k, l);
  }

  Future<void> removeAt(String k, int i) async {
    final l = list(k);
    if (i >= 0 && i < l.length) l.removeAt(i);
    await saveList(k, l);
  }

  List<String> strings(String k) {
    try {
      return (jsonDecode(p.getString(k) ?? '[]') as List).map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveStrings(String k, List<String> l) async {
    await p.setString(k, jsonEncode(l));
    notifyListeners();
  }

  // ---- streak
  int get streakStart => p.getInt('streakStart') ?? nowMs();
  int get streakMs => max(0, nowMs() - streakStart);
  int get streakDays => streakMs ~/ kDay;
  int get goal => intv('goal', 90);

  Future<void> setStreakStart(int t) async {
    await p.setInt('streakStart', t);
    Native.refreshWidget();
    notifyListeners();
  }

  int get bestMs {
    var b = streakMs;
    for (final r in list('relapses')) {
      b = max(b, (r['ms'] as num?)?.toInt() ?? 0);
    }
    return b;
  }

  Future<void> relapse(String trigger, String note) async {
    final n = nowMs();
    await add('relapses', {'t': n, 'start': streakStart, 'ms': n - streakStart, 'trigger': trigger, 'note': note});
    await setStreakStart(n);
  }

  /// Deleting the most recent relapse restores the streak it ended.
  Future<void> deleteRelapse(int i) async {
    final l = list('relapses');
    if (i < 0 || i >= l.length) return;
    if (i == l.length - 1 && streakStart >= ((l[i]['t'] as num?)?.toInt() ?? 0)) {
      await setStreakStart((l[i]['start'] as num).toInt());
    }
    await removeAt('relapses', i);
  }

  Future<void> editRelapse(int i, String trigger, String note) async {
    final l = list('relapses');
    if (i < 0 || i >= l.length) return;
    l[i]['trigger'] = trigger;
    l[i]['note'] = note;
    await saveList('relapses', l);
  }

  // ---- pledge
  bool get pledgedToday => intv('pledgeDay') == dayKey(nowMs());

  // ---- recovery plan
  int get planDay => ((dayStart(nowMs()) - intv('planStart', dayStart(nowMs()))) / kDay).round() + 1;
  bool planDone(int d) => strings('planDone').contains('$d');
  int get planDoneCount => strings('planDone').length;

  Future<void> togglePlan(int d) async {
    final l = strings('planDone');
    if (!l.remove('$d')) l.add('$d');
    await saveStrings('planDone', l);
  }

  Future<void> restartPlan() async {
    await p.setInt('planStart', dayStart(nowMs()));
    await saveStrings('planDone', []);
  }

  List<List<String>> get plan => buildPlan(str('mainTrigger', 'Boredom'), str('riskTime', 'Late night'));

  // ---- calendar status
  StatusMap statusMap() => StatusMap(this);

  // ---- triggers & hours
  Map<String, int> triggerCounts() {
    final m = <String, int>{};
    for (final k in ['urges', 'relapses']) {
      for (final o in list(k)) {
        final t = (o['trigger'] ?? 'Other').toString();
        if (t == 'Panic button') continue;
        m[t] = (m[t] ?? 0) + 1;
      }
    }
    return m;
  }

  List<int> hourBuckets() {
    final b = [0, 0, 0, 0];
    for (final k in ['urges', 'relapses']) {
      for (final o in list(k)) {
        final h = DateTime.fromMillisecondsSinceEpoch((o['t'] as num).toInt()).hour;
        b[h ~/ 6]++;
      }
    }
    return b;
  }

  // ---- backup
  String export() {
    final m = <String, dynamic>{};
    for (final k in p.getKeys()) {
      final v = p.get(k);
      if (k == 'aiKey') continue;
      m[k] = [v is int ? 'I' : v is bool ? 'B' : 'S', v];
    }
    return const JsonEncoder.withIndent(' ').convert(m);
  }

  Future<bool> importJson(String s) async {
    try {
      final m = jsonDecode(s.trim()) as Map<String, dynamic>;
      final key = p.getString('aiKey');
      await p.clear();
      for (final e in m.entries) {
        final a = e.value as List;
        switch (a[0]) {
          case 'I': await p.setInt(e.key, (a[1] as num).toInt()); break;
          case 'B': await p.setBool(e.key, a[1] as bool); break;
          default: await p.setString(e.key, a[1].toString());
        }
      }
      if (key != null) await p.setString('aiKey', key);
      Native.refreshWidget();
      Native.scheduleReminder();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> resetAll() async {
    final theme = str('theme', 'system');
    await p.clear();
    await p.setString('theme', theme);
    await init();
    Native.refreshWidget();
    Native.scheduleReminder();
    notifyListeners();
  }
}

class StatusMap {
  final List<List<int>> iv = [];
  final Set<int> rel = {};
  final Map<int, bool> chk = {};
  final int n = nowMs();

  StatusMap(Store s) {
    for (final o in s.list('relapses')) {
      iv.add([(o['start'] as num).toInt(), (o['t'] as num).toInt()]);
      rel.add(dayStart((o['t'] as num).toInt()));
    }
    iv.add([s.streakStart, 8640000000000000]);
    for (final o in s.list('checkins')) {
      final d = (o['day'] as num).toInt();
      final c = o['clean'] != false;
      chk[d] = (chk[d] ?? true) && c;
    }
  }

  /// How many of the last [days] days (today included) were clean.
  int cleanInLast(int days) {
    final d = DateTime.fromMillisecondsSinceEpoch(n);
    var c = 0;
    for (var i = 0; i < days; i++) {
      if (get(DateTime(d.year, d.month, d.day - i).millisecondsSinceEpoch) == DayStatus.clean) c++;
    }
    return c;
  }

  int get firstYear => DateTime.fromMillisecondsSinceEpoch(iv.map((v) => v[0]).reduce(min)).year;

  DayStatus get(int ds) {
    if (ds > n) return DayStatus.future;
    if (rel.contains(ds)) return DayStatus.relapse;
    final c = chk[dayKey(ds)];
    if (c != null) return c ? DayStatus.clean : DayStatus.slip;
    final mid = ds + 12 * kHour;
    for (final v in iv) {
      final end = min(v[1], n);
      if (v[0] <= mid && end >= min(mid, n) && (mid <= n || v[0] <= ds)) return DayStatus.clean;
    }
    return DayStatus.none;
  }
}
