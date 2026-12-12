import 'package:flutter/material.dart';

import '../content.dart';
import '../sheets.dart';
import '../store.dart';
import '../ui.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final s = Store.I;
  int seg = 0;
  static const keys = ['checkins', 'urges', 'relapses'];
  static const names = ['Check-ins', 'Urges', 'Relapses'];

  @override
  Widget build(BuildContext context) {
    final items = s.list(keys[seg]);
    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
      h1('Journal'),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => seg = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: seg == i ? C.accent : Colors.transparent, borderRadius: BorderRadius.circular(13)),
                  child: Text('${names[i]} (${s.list(keys[i]).length})',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: seg == i ? C.text : C.sub)),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      Btn(['+ New check-in', '+ Log an urge', 'Log a relapse'][seg], color: seg == 2 ? C.card2 : C.accent, onTap: () {
        if (seg == 0) {
          checkinSheet(context);
        } else if (seg == 1) {
          urgeSheet(context);
        } else {
          relapseSheet(context);
        }
      }),
      const SizedBox(height: 14),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.all(30),
          child: sub(
              [
                'No check-ins yet. A quick daily check-in helps you spot patterns.',
                'No urges logged. Logging them, even resisted ones, shows you your triggers.',
                'No relapses logged. Keep it that way 💪',
              ][seg],
              align: TextAlign.center),
        ),
      for (var i = items.length - 1; i >= 0; i--) _entry(items[i], i),
      if (items.isNotEmpty) Center(child: sub('Long-press an entry to edit or delete it', size: 12)),
    ]);
  }

  Widget _entry(Map<String, dynamic> o, int i) {
    final note = (o['note'] ?? '').toString();
    final List<Widget> top;
    if (seg == 0) {
      final m = (((o['mood'] as num?) ?? 3).toInt() - 1).clamp(0, 4);
      final clean = o['clean'] != false;
      top = [
        Text('${moods[m]} ${moodNames[m]}  ·  urge ${o['urge']}/10', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: C.text)),
        const SizedBox(height: 3),
        Text(clean ? '✓ Stayed clean' : '✗ Slipped', style: TextStyle(color: clean ? C.mint : C.warn, fontWeight: FontWeight.w700, fontSize: 13)),
      ];
    } else if (seg == 1) {
      final r = o['resisted'] == true;
      top = [
        Text('Urge ${o['intensity']}/10  ·  ${o['trigger']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: C.text)),
        const SizedBox(height: 3),
        Text(r ? '💪 Resisted' : 'Gave in', style: TextStyle(color: r ? C.mint : C.danger, fontWeight: FontWeight.w700, fontSize: 13)),
      ];
    } else {
      top = [
        Text('Streak ended at ${fmtDur((o['ms'] as num).toInt())}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: C.text)),
        const SizedBox(height: 3),
        Text('Trigger: ${o['trigger']}', style: const TextStyle(color: C.danger, fontWeight: FontWeight.w700, fontSize: 13)),
      ];
    }
    return GestureDetector(
      onLongPress: () => _menu(i),
      child: Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ...top,
          if (note.isNotEmpty) ...[const SizedBox(height: 8), Text(note, style: const TextStyle(color: Color(0xDDF2F4FF), fontSize: 14))],
          const SizedBox(height: 8),
          Text(fmtDate((o['t'] as num).toInt()), style: const TextStyle(color: C.sub, fontSize: 12)),
        ]),
      ),
    );
  }

  Future<void> _menu(int i) async {
    final a = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (seg == 2)
            ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Edit'), onTap: () => Navigator.pop(c, 'edit')),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: C.danger),
            title: const Text('Delete', style: TextStyle(color: C.danger)),
            onTap: () => Navigator.pop(c, 'delete'),
          ),
        ]),
      ),
    );
    if (!mounted) return;
    if (a == 'edit') {
      await sheet(context, RelapseSheet(editIndex: i));
    } else if (a == 'delete') {
      final ok = await confirm(context, 'Delete this entry?',
          seg == 2 ? 'If this is your most recent relapse, your previous streak will be restored.' : "This can't be undone.",
          ok: 'Delete', okColor: C.danger);
      if (!ok) return;
      if (seg == 2) {
        await s.deleteRelapse(i);
      } else {
        await s.removeAt(keys[seg], i);
      }
    }
  }
}
