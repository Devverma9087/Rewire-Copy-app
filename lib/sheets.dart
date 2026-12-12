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
      const Text('🤝', textAlign: TextAlign.center, style: TextStyle(fontSize: 46)),
      const SizedBox(height: 8),
      Center(child: h2("Today's pledge")),
      const SizedBox(height: 14),
      Text(pledgeText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5, color: C.text)),
      const SizedBox(height: 22),
      Builder(
        builder: (c) => Btn('I pledge', color: C.mint, fg: C.bg, onTap: () async {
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
                decoration: BoxDecoration(color: mood == i ? C.accent : C.card2, borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  Text(moods[i], style: const TextStyle(fontSize: 24)),
                  Text(moodNames[i], style: TextStyle(fontSize: 11, color: mood == i ? C.text : C.sub)),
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
  final note = TextEditingController();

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
        sub("It's okay. A slip isn't the end. What matters is what you do next.\n\n"
            'This ends your current streak of ${fmtDur(_s.streakMs)} and starts a new one now. '
            'Your best streak and history stay.'),
      const SizedBox(height: 16),
      label('What triggered it?'),
      const SizedBox(height: 10),
      ChoiceChips(options: triggers, selected: trig, onChanged: (i) => setState(() => trig = i)),
      const SizedBox(height: 14),
      TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'What will you do differently next time?')),
      const SizedBox(height: 18),
      Btn(edit ? 'Save' : 'Reset streak', color: edit ? C.accent : C.danger, onTap: () async {
        if (edit) {
          await _s.editRelapse(widget.editIndex!, triggers[trig], note.text.trim());
        } else {
          await _s.relapse(triggers[trig], note.text.trim());
        }
        if (!context.mounted) return;
        Navigator.pop(context, true);
      }),
    ]);
  }
}

Future<void> relapseSheet(BuildContext context) async {
  final ok = await sheet<bool>(context, const RelapseSheet());
  if (ok == true && context.mounted) toast(context, "New streak started. You've got this.");
}
