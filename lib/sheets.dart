import 'package:flutter/material.dart';

import 'content.dart';
import 'store.dart';
import 'ui.dart';

final _s = Store.I;

Future<void> pledgeSheet(BuildContext context) async {
  if (_s.pledgedToday) {
    toast(context, 'You already pledged today. Keep it 💪');
    return;
  }
  await sheet(
    context,
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Center(child: IconBadge(Icons.handshake_outlined, size: 64)),
      const SizedBox(height: 12),
      Center(child: h2("Today's pledge")),
      const SizedBox(height: 14),
      Text(pledgeText, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.5, color: C.text)),
      const SizedBox(height: 22),
      Builder(
        builder: (c) => Btn('I pledge', color: C.mint, onTap: () async {
          await _s.setNum('pledgeDay', dayKey(nowMs()));
          if (c.mounted) Navigator.pop(c);
        }),
      ),
    ]),
  );
}

class _CheckinSheet extends StatefulWidget {
  const _CheckinSheet();
  @override
  State<_CheckinSheet> createState() => _CheckinSheetState();
}

class _CheckinSheetState extends State<_CheckinSheet> {
  int mood = 3;
  double urge = 3;
  bool clean = true;
  final note = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      h2('Daily check-in'),
      const SizedBox(height: 16),
      label('How are you feeling?'),
      const SizedBox(height: 10),
      Row(children: [
        for (var i = 0; i < 5; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => mood = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: mood == i ? C.accent : C.card2, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  Text(moods[i], style: const TextStyle(fontSize: 24)),
                  Text(moodNames[i], style: TextStyle(fontSize: 11, color: mood == i ? C.onAccent : C.sub)),
                ]),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 18),
      label('Urge level today: ${urge.round()}/10'),
      Slider(value: urge, min: 0, max: 10, divisions: 10, onChanged: (v) => setState(() => urge = v)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('I stayed clean today'),
        value: clean,
        onChanged: (v) => setState(() => clean = v),
      ),
      TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'Notes (optional)')),
      const SizedBox(height: 18),
      Btn('Save check-in', onTap: () async {
        await _s.add('checkins', {
          't': nowMs(), 'day': dayKey(nowMs()), 'mood': mood + 1, 'urge': urge.round(), 'clean': clean, 'note': note.text.trim(),
        });
        if (!context.mounted) return;
        Navigator.pop(context, clean);
      }),
    ]);
  }
}

Future<void> checkinSheet(BuildContext context) async {
  final clean = await sheet<bool>(context, const _CheckinSheet());
  if (!context.mounted || clean == null) return;
  toast(context, 'Check-in saved');
  if (!clean) await relapseSheet(context);
}

class _UrgeSheet extends StatefulWidget {
  const _UrgeSheet();
  @override
  State<_UrgeSheet> createState() => _UrgeSheetState();
}

class _UrgeSheetState extends State<_UrgeSheet> {
  double intensity = 5;
  int trig = 0;
  bool resisted = true;
  final note = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      h2('Log an urge'),
      const SizedBox(height: 6),
      sub('Logging urges, even the ones you beat, shows you your patterns.'),
      const SizedBox(height: 16),
      label('Intensity: ${intensity.round()}/10'),
      Slider(value: intensity, min: 0, max: 10, divisions: 10, onChanged: (v) => setState(() => intensity = v)),
      label('What triggered it?'),
      const SizedBox(height: 10),
      ChoiceChips(options: triggers, selected: trig, onChanged: (i) => setState(() => trig = i)),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('I resisted it'),
        value: resisted,
        onChanged: (v) => setState(() => resisted = v),
      ),
      TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'What was going on? (optional)')),
      const SizedBox(height: 18),
      Btn('Save', onTap: () async {
        await _s.add('urges', {
          't': nowMs(), 'intensity': intensity.round(), 'trigger': triggers[trig], 'resisted': resisted, 'note': note.text.trim(),
        });
        if (!context.mounted) return;
        Navigator.pop(context, resisted);
      }),
    ]);
  }
}

Future<void> urgeSheet(BuildContext context) async {
  final resisted = await sheet<bool>(context, const _UrgeSheet());
  if (!context.mounted || resisted == null) return;
  toast(context, resisted ? 'Urge resisted. Well done 💪' : 'Logged');
  if (!resisted) await relapseSheet(context);
}

class RelapseSheet extends StatefulWidget {
  final int? editIndex;
  const RelapseSheet({super.key, this.editIndex});
  @override
  State<RelapseSheet> createState() => _RelapseSheetState();
}

class _RelapseSheetState extends State<RelapseSheet> {
  int trig = 0;
  int? at; // null = just now
  final note = TextEditingController();

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final init = at == null ? now : DateTime.fromMillisecondsSinceEpoch(at!);
    final d = await showDatePicker(context: context, firstDate: DateTime(2000), lastDate: now, initialDate: init, helpText: 'When did it happen?');
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(init));
    if (t == null || !mounted) return;
    final ms = DateTime(d.year, d.month, d.day, t.hour, t.minute).millisecondsSinceEpoch;
    if (ms > nowMs()) {
      setState(() => at = nowMs());
      return;
    }
    setState(() => at = ms);
  }

  String _effect() {
    final t = at;
    if (t == null) {
      return 'This ends your current streak of ${fmtDur(_s.streakMs)} and starts a new one now. Your best streak and history stay.';
    }
    if (t >= _s.streakStart) {
      return 'Your streak will end at ${fmtDur(t - _s.streakStart)}, and the new one will count from ${fmtDate(t)}.';
    }
    return 'This was before your current streak, so the current streak stays. Only your history and calendar change.';
  }

  @override
  void initState() {
    super.initState();
    final i = widget.editIndex;
    if (i != null) {
      final r = _s.list('relapses')[i];
      trig = triggers.indexOf((r['trigger'] ?? 'Other').toString()).clamp(0, triggers.length - 1);
      note.text = (r['note'] ?? '').toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.editIndex != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      h2(edit ? 'Edit relapse' : 'Log a relapse'),
      const SizedBox(height: 8),
      if (!edit)
        sub("It's okay. A slip isn't the end. What matters is what you do next."),
      if (!edit) ...[
        const SizedBox(height: 16),
        label('When did it happen?'),
        const SizedBox(height: 10),
        ChoiceChips(options: const ['Just now', 'Earlier: pick date & time'], selected: at == null ? 0 : 1, onChanged: (i) {
          if (i == 0) {
            setState(() => at = null);
          } else {
            _pickTime();
          }
        }),
        if (at != null) ...[
          const SizedBox(height: 10),
          Box(
            color: C.card2,
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            onTap: _pickTime,
            child: Row(children: [
              Icon(Icons.event_outlined, size: 20, color: C.text),
              const SizedBox(width: 12),
              Expanded(child: Text(fmtDate(at!), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: C.text))),
              label('Change'),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        sub(_effect()),
      ],
      const SizedBox(height: 16),
      label('What triggered it?'),
      const SizedBox(height: 10),
      ChoiceChips(options: triggers, selected: trig, onChanged: (i) => setState(() => trig = i)),
      const SizedBox(height: 14),
      TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'What will you do differently next time?')),
      const SizedBox(height: 18),
      Btn(edit ? 'Save' : (at == null || at! >= _s.streakStart) ? 'Reset streak' : 'Add to history', color: edit ? C.accent : C.danger, onTap: () async {
        if (edit) {
          await _s.editRelapse(widget.editIndex!, triggers[trig], note.text.trim());
        } else {
          final current = at == null || at! >= _s.streakStart;
          await _s.relapse(triggers[trig], note.text.trim(), at: at);
          if (!context.mounted) return;
          Navigator.pop(context, current);
          return;
        }
        if (!context.mounted) return;
        Navigator.pop(context, true);
      }),
    ]);
  }
}

Future<void> relapseSheet(BuildContext context) async {
  final ok = await sheet<bool>(context, const RelapseSheet());
  if (ok == null || !context.mounted) return;
  toast(context, ok ? "New streak started. You've got this." : 'Added to your history');
}
