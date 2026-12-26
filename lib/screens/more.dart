import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../content.dart';
import '../native.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets.dart';
import 'assessment.dart';
import 'plan.dart';
import 'wallpaper.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> with WidgetsBindingObserver {
  final s = Store.I;
  bool vpnOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshVpn();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) _refreshVpn();
  }

  Future<void> _refreshVpn() async {
    final r = await Native.blockerRunning();
    if (mounted) setState(() => vpnOn = r);
  }

  void _push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final last = s.list('assessments');
    return ListView(padding: EdgeInsets.fromLTRB(18, 16, 18, navPad(context)), children: [
      const TopBar('More'),
      const SizedBox(height: 18),
      _tile(Icons.checklist, '30-day recovery plan', 'Day ${s.planDay.clamp(1, 30)} · ${s.planDoneCount}/30 done', () => _push(const PlanScreen())),
      _tile(Icons.explore_outlined, 'Self-assessment',
          last.isEmpty ? 'Take the assessment' : 'Last result: ${last.last['level']} (${last.last['score']}/24) · retake',
          () => _push(const AssessmentFlow(onboarding: false))),
      _tile(Icons.wallpaper, 'Wallpaper maker', 'Turn your streak and a quote into a wallpaper', () => _push(const WallpaperScreen())),
      _tile(Icons.help_outline, 'How it works', 'The science and the tools', () => _push(const HowItWorksScreen())),
      _appearance(),
      _blocker(),
      _reminder(),
      _streakGoal(),
      _lock(),
      _widgetCard(),
      _data(),
      const SizedBox(height: 10),
      Center(child: sub('Rewire 2.1 · personal build · data stays on this phone', size: 12)),
    ]);
  }

  Widget _tile(IconData e, String t, String d, VoidCallback onTap) => Box(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          IconBadge(e),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15.5, color: C.text)),
              const SizedBox(height: 2),
              sub(d, size: 12.5),
            ]),
          ),
          const CornerArrow(),
        ]),
      );

  Widget _section(String title, List<Widget> children, {Widget? trailing}) => Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: h2(title)), if (trailing != null) trailing]),
          const SizedBox(height: 6),
          ...children,
        ]),
      );

  Widget _switch(String t, bool v, ValueChanged<bool> on, {String? subtitle}) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t, style: TextStyle(fontSize: 15, color: C.text)),
        subtitle: subtitle == null ? null : Text(subtitle, style: TextStyle(color: C.sub, fontSize: 12)),
        value: v,
        onChanged: on,
      );

  // ------------------------------------------------------------ appearance
  Widget _appearance() {
    const modes = ['system', 'light', 'dark'];
    return _section('Appearance', [
      const SizedBox(height: 6),
      ChoiceChips(
        options: const ['System', 'Light', 'Dark'],
        selected: modes.indexOf(s.str('theme', 'system')).clamp(0, 2),
        onChanged: (i) => s.setStr('theme', modes[i]),
      ),
    ]);
  }

  // ------------------------------------------------------------ blocker
  Widget _blocker() {
    final custom = s.strings('customBlocked');
    return _section('Website blocker', [
      sub('Filters adult sites on the whole phone, in every browser and app, with a local DNS filter. '
          'Only website lookups pass through it; nothing is logged.'),
      const SizedBox(height: 12),
      Btn(vpnOn ? 'Turn blocker off' : 'Turn blocker on', color: vpnOn ? C.card2 : C.mint, onTap: () async {
        if (vpnOn) {
          if (await _stopCountdown()) {
            await s.setFlag('blockerOn', false);
            await Native.stopBlocker();
          }
        } else {
          s.suppressLockUntil = nowMs() + 30000;
          final ok = await Native.startBlocker();
          if (ok) await s.setFlag('blockerOn', true);
          if (mounted) toast(context, ok ? 'Blocker is on 🛡️' : 'The blocker needs VPN permission to work');
        }
        await Future.delayed(const Duration(milliseconds: 600));
        _refreshVpn();
      }),
      const SizedBox(height: 6),
      _switch('Family-safe DNS', s.flag('familyDns', true), (v) async {
        await s.setFlag('familyDns', v);
        Native.reloadBlocker();
      }, subtitle: 'Blocks millions of adult sites via Cloudflare for Families'),
      _switch('Force SafeSearch', s.flag('safeSearch', true), (v) async {
        await s.setFlag('safeSearch', v);
        Native.reloadBlocker();
      }, subtitle: 'Google, Bing and DuckDuckGo'),
      _switch('YouTube Restricted Mode', s.flag('ytRestrict', false), (v) async {
        await s.setFlag('ytRestrict', v);
        Native.reloadBlocker();
      }),
      const SizedBox(height: 6),
      label('My blocked sites'),
      for (final d in custom)
        Row(children: [
          Icon(Icons.block, size: 17, color: C.danger),
          const SizedBox(width: 10),
          Expanded(child: Text(d, style: TextStyle(color: C.text))),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: C.sub),
            onPressed: () async {
              await s.saveStrings('customBlocked', s.strings('customBlocked')..remove(d));
              Native.reloadBlocker();
            },
          ),
        ]),
      const SizedBox(height: 6),
      Btn('+ Add a site', small: true, color: C.card2, onTap: () async {
        final t = await promptText(context, 'Block a site', hint: 'example.com', type: TextInputType.url);
        if (t == null) return;
        final d = normDomain(t);
        if (d == null) {
          if (mounted) toast(context, 'Enter a site like example.com');
          return;
        }
        final l = s.strings('customBlocked');
        if (!l.contains(d)) await s.saveStrings('customBlocked', l..add(d));
        Native.reloadBlocker();
      }),
      const SizedBox(height: 14),
      sub('For stronger protection:\n'
          '• Android Settings → Network → VPN → Rewire ⚙ → turn on "Always-on VPN" and "Block connections without VPN".\n'
          '• Set Private DNS to "Off" or "Automatic".\n'
          '• In Chrome: Settings → Privacy → "Use secure DNS" off.', size: 12.5),
      const SizedBox(height: 10),
      Btn('Open Android VPN settings', small: true, color: C.card2, onTap: () {
        s.suppressLockUntil = nowMs() + 120000;
        Native.openVpnSettings();
      }),
    ], trailing: Pill(vpnOn ? 'Active' : 'Off', vpnOn ? C.mint : C.card2));
  }

  Future<bool> _stopCountdown() async {
    final r = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => const _CountdownDialog(),
    );
    return r ?? false;
  }

  // ------------------------------------------------------------ reminder
  Widget _reminder() {
    final t = TimeOfDay(hour: s.intv('remH', 21), minute: s.intv('remM', 0));
    return _section('Daily reminder', [
      _switch('Remind me to check in', s.flag('remOn'), (v) async {
        if (v) {
          s.suppressLockUntil = nowMs() + 30000;
          await Native.requestNotifications();
        }
        await s.setFlag('remOn', v);
        Native.scheduleReminder();
      }),
      Row(children: [
        Expanded(child: Text('Time: ${t.format(context)}', style: TextStyle(color: C.text))),
        Btn('Change', small: true, color: C.card2, onTap: () async {
          final p = await showTimePicker(context: context, initialTime: t);
          if (p == null) return;
          await s.setNum('remH', p.hour);
          await s.setNum('remM', p.minute);
          Native.scheduleReminder();
        }),
      ]),
    ]);
  }

  // ------------------------------------------------------------ streak & goal
  Widget _streakGoal() {
    return _section('Streak & goal', [
      Row(children: [
        Expanded(child: Text('Started: ${fmtDate(s.streakStart)}', style: TextStyle(color: C.text))),
        Btn('Edit', small: true, color: C.card2, onTap: () async {
          final st = DateTime.fromMillisecondsSinceEpoch(s.streakStart);
          final d = await showDatePicker(context: context, firstDate: DateTime(2000), lastDate: DateTime.now(), initialDate: st);
          if (d == null || !mounted) return;
          final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(st));
          var dt = DateTime(d.year, d.month, d.day, t?.hour ?? 0, t?.minute ?? 0);
          if (dt.isAfter(DateTime.now())) dt = DateTime.now();
          await s.setStreakStart(dt.millisecondsSinceEpoch);
        }),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: Text('Goal: ${s.goal} days', style: TextStyle(color: C.text))),
        Btn('Change', small: true, color: C.card2, onTap: () async {
          final t = await promptText(context, 'Goal (days)', initial: '${s.goal}', type: TextInputType.number);
          final g = int.tryParse(t ?? '');
          if (g != null && g > 0) await s.setNum('goal', g);
        }),
      ]),
    ]);
  }

  // ------------------------------------------------------------ lock
  Widget _lock() {
    final hasPin = s.str('pin').isNotEmpty;
    return _section('Privacy lock', [
      sub(hasPin ? 'The app asks for your PIN every time you open it.' : 'Lock the app with a PIN so nobody else can open it.'),
      const SizedBox(height: 10),
      Row(children: [
        Btn(hasPin ? 'Change PIN' : 'Set PIN', small: true, onTap: () async {
          final p = await promptText(context, 'Choose a 4-8 digit PIN', type: TextInputType.number, obscure: true);
          if (p == null) return;
          if (!RegExp(r'^\d{4,8}$').hasMatch(p)) {
            if (mounted) toast(context, 'PIN must be 4-8 digits');
            return;
          }
          await s.setStr('pin', p);
          if (mounted) toast(context, 'PIN set');
        }),
        const SizedBox(width: 8),
        if (hasPin)
          Btn('Remove', small: true, color: C.card2, onTap: () async {
            await s.p.remove('pin');
            await s.setFlag('bio', false);
          }),
      ]),
      if (hasPin)
        _switch('Unlock with fingerprint / face', s.flag('bio'), (v) async {
          if (v) {
            s.suppressLockUntil = nowMs() + 30000;
            try {
              final auth = LocalAuthentication();
              final can = await auth.canCheckBiometrics || await auth.isDeviceSupported();
              if (!can) {
                if (mounted) toast(context, 'No fingerprint or face unlock set up on this phone');
                return;
              }
              final ok = await auth.authenticate(localizedReason: 'Confirm to enable biometric unlock');
              if (!ok) return;
            } on PlatformException {
              if (mounted) toast(context, 'Biometric unlock is not available');
              return;
            }
          }
          await s.setFlag('bio', v);
        }),
    ]);
  }

  Widget _widgetCard() => _section('Home-screen widget', [
        sub('Long-press your home screen → Widgets → Rewire to add a live streak counter.'),
      ]);

  // ------------------------------------------------------------ data
  Widget _data() {
    return _section('Your data', [
      sub('Everything is stored only on this phone. Export a backup before changing phones. (Your API key is not included.)'),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Btn('Export', small: true, color: C.card2, onTap: () {
          s.suppressLockUntil = nowMs() + 120000;
          Native.share(s.export());
        }),
        Btn('Copy backup', small: true, color: C.card2, onTap: () async {
          await Clipboard.setData(ClipboardData(text: s.export()));
          if (mounted) toast(context, 'Backup copied to clipboard');
        }),
        Btn('Import', small: true, color: C.card2, onTap: () async {
          final t = await promptText(context, 'Paste your backup', multi: true);
          if (t == null || t.isEmpty) return;
          final ok = await s.importJson(t);
          if (mounted) toast(context, ok ? 'Backup restored' : "That doesn't look like a valid backup");
        }),
        Btn('Reset all', small: true, outline: true, color: C.danger, onTap: () async {
          if (await confirm(context, 'Erase everything?',
              'All streaks, check-ins, urges, relapses and settings will be permanently deleted from this phone.',
              ok: 'Erase', okColor: C.danger)) {
            await Native.stopBlocker();
            await s.resetAll();
          }
        }),
      ]),
    ]);
  }
}

String? normDomain(String s) {
  var d = s.trim().toLowerCase().replaceFirst(RegExp(r'^[a-z]+://'), '');
  d = d.split('/').first.split(':').first;
  if (d.startsWith('www.')) d = d.substring(4);
  return RegExp(r'^[a-z0-9.-]+\.[a-z]{2,}$').hasMatch(d) ? d : null;
}

class _CountdownDialog extends StatefulWidget {
  const _CountdownDialog();
  @override
  State<_CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<_CountdownDialog> {
  int left = 20;
  Timer? t;

  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => left--);
      if (left <= 0) t?.cancel();
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Turn off the blocker?'),
      content: Text('Take a breath first. If you still want it off, the button unlocks in 20 seconds.',
          style: TextStyle(color: C.sub, height: 1.4)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it on', style: TextStyle(fontWeight: FontWeight.w500))),
        TextButton(
          onPressed: left > 0 ? null : () => Navigator.pop(context, true),
          child: Text(left > 0 ? 'Wait ${left}s' : 'Turn off', style: TextStyle(color: left > 0 ? C.sub : C.danger)),
        ),
      ],
    );
  }
}

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return AppPage(title: 'How it works',
      body: ListView(padding: const EdgeInsets.all(18), children: [
        for (final h in howItWorks)
          Box(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h[0], style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  h2(h[1]),
                  const SizedBox(height: 6),
                  sub(h[2], size: 14),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}
