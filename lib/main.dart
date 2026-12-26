import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'native.dart';
import 'screens/assessment.dart';
import 'screens/coach.dart';
import 'screens/home.dart';
import 'screens/journal.dart';
import 'screens/more.dart';
import 'screens/progress.dart';
import 'store.dart';
import 'ui.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.I.init();
  C.dark = wantsDark();
  Native.refreshWidget();
  runApp(const RewireApp());
}

/// The saved choice (system, light or dark) resolved to the mode to show now.
bool wantsDark() {
  final t = Store.I.str('theme', 'system');
  if (t == 'system') return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  return t == 'dark';
}

class RewireApp extends StatefulWidget {
  const RewireApp({super.key});
  @override
  State<RewireApp> createState() => _RewireAppState();
}

class _RewireAppState extends State<RewireApp> with WidgetsBindingObserver {
  final s = Store.I;
  late bool locked = s.str('pin').isNotEmpty;
  int pausedAt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    s.addListener(_syncTheme);
  }

  /// Colours come from [C], not from an inherited widget, so every element is
  /// rebuilt when the mode changes. State (open tab, scroll, typed text) is kept.
  void _syncTheme() {
    final d = wantsDark();
    if (d == C.dark) return;
    C.dark = d;
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    setState(() {});
    context.visitChildElements(rebuild);
  }

  @override
  void didChangePlatformBrightness() => _syncTheme();

  @override
  void dispose() {
    s.removeListener(_syncTheme);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.paused || st == AppLifecycleState.hidden) {
      if (pausedAt == 0) pausedAt = nowMs();
    } else if (st == AppLifecycleState.resumed) {
      final away = pausedAt == 0 ? 0 : nowMs() - pausedAt;
      pausedAt = 0;
      // Lock again after 10 s in the background, unless the app itself opened a system screen.
      if (s.str('pin').isNotEmpty && away > 10000 && nowMs() > s.suppressLockUntil) {
        setState(() => locked = true);
      }
      s.changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rewire',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: C.dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: C.dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: C.bg,
          systemNavigationBarIconBrightness: C.dark ? Brightness.light : Brightness.dark,
        ),
        child: child!,
      ),
      home: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          if (locked && s.str('pin').isNotEmpty) return LockScreen(onUnlock: () => setState(() => locked = false));
          if (!s.flag('onboarded')) return AssessmentFlow(onDone: () => setState(() {}));
          return const Shell();
        },
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  @override
  Widget build(BuildContext context) {
    // Rebuilds the tabs whenever stored data changes, so lists and switches stay current.
    return ListenableBuilder(
      listenable: Listenable.merge([Store.I, shellTab]),
      builder: (context, _) => Scaffold(
        extendBody: true,
        body: Backdrop(
          child: SafeArea(
            bottom: false,
            // Not const on purpose: identical const widgets would skip the rebuild.
            // ignore: prefer_const_literals_to_create_immutables, prefer_const_constructors
            child: IndexedStack(index: shellTab.value, children: [
              // ignore: prefer_const_constructors
              HomeScreen(),
              // ignore: prefer_const_constructors
              ProgressScreen(),
              // ignore: prefer_const_constructors
              JournalScreen(),
              // ignore: prefer_const_constructors
              CoachScreen(),
              // ignore: prefer_const_constructors
              MoreScreen(),
            ]),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: _NavBar(selected: shellTab.value, onTap: (i) => shellTab.value = i),
          ),
        ),
      ),
    );
  }
}

/// Floating black bar: the open tab is a white pill, the others are round icons.
class _NavBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;
  const _NavBar({required this.selected, required this.onTap});

  static const items = [
    (Icons.speed, 'Home'),
    (Icons.insights, 'Progress'),
    (Icons.article_outlined, 'Journal'),
    (Icons.forum_outlined, 'Coach'),
    (Icons.more_horiz, 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    const gap = 5.0;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: C.dark ? const Color(0xFF1C211E) : const Color(0xFF0B0B0C),
        borderRadius: BorderRadius.circular(31),
        border: C.dark ? Border.all(color: const Color(0x1FFFFFFF)) : null,
      ),
      child: LayoutBuilder(builder: (_, box) {
        // Shrinks the round icons on narrow phones so the open tab's label always fits.
        final h = min(50.0, (box.maxWidth - 125) / 4);
        final wide = box.maxWidth - (items.length - 1) * (h + gap);
        return Row(children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : gap),
              child: Semantics(
                button: true,
                selected: i == selected,
                label: items[i].$2,
                excludeSemantics: true,
                onTap: () => onTap(i),
                child: GestureDetector(
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    width: i == selected ? wide : h,
                    height: h,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(h / 2),
                      border: Border.all(color: i == selected ? Colors.white : const Color(0x33FFFFFF)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(items[i].$1, size: 21, color: i == selected ? const Color(0xFF0B0B0C) : Colors.white),
                        if (i == selected) ...[
                          const SizedBox(width: 9),
                          Text(items[i].$2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF0B0B0C))),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]);
      }),
    );
  }
}

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlock;
  const LockScreen({super.key, required this.onUnlock});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final s = Store.I;
  String entered = '';
  bool wrong = false;

  @override
  void initState() {
    super.initState();
    if (s.flag('bio')) WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
  }

  Future<void> _bio() async {
    s.suppressLockUntil = nowMs() + 30000;
    try {
      final ok = await LocalAuthentication().authenticate(localizedReason: 'Unlock Rewire');
      if (ok) widget.onUnlock();
    } on PlatformException {
      // fall back to the PIN
    } catch (_) {}
  }

  void _key(String k) {
    HapticFeedback.selectionClick();
    setState(() {
      wrong = false;
      if (k == '⌫') {
        if (entered.isNotEmpty) entered = entered.substring(0, entered.length - 1);
      } else if (entered.length < 8) {
        entered += k;
      }
    });
    final pin = s.str('pin');
    if (entered.length >= pin.length) {
      if (entered == pin) {
        widget.onUnlock();
      } else if (entered.length == pin.length) {
        HapticFeedback.heavyImpact();
        setState(() {
          wrong = true;
          entered = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final len = s.str('pin').length;
    Widget key(String k) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: AspectRatio(
              aspectRatio: 1.4,
              child: Material(
                color: k.isEmpty ? Colors.transparent : C.card,
                borderRadius: BorderRadius.circular(26),
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: k.isEmpty ? null : () => k == 'bio' ? _bio() : _key(k),
                  child: Center(
                    child: k == 'bio'
                        ? Icon(Icons.fingerprint, size: 30, color: C.mint)
                        : Text(k, style: TextStyle(fontSize: 27, fontWeight: FontWeight.w300, color: C.text)),
                  ),
                ),
              ),
            ),
          ),
        );
    return Scaffold(
      body: Backdrop(child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(children: [
            const Spacer(),
            const RewireLogo(size: 76),
            const SizedBox(height: 12),
            h1('Rewire'),
            const SizedBox(height: 6),
            Text(wrong ? 'Wrong PIN, try again' : 'Enter your PIN', style: TextStyle(color: wrong ? C.danger : C.sub)),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < len; i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: i < entered.length ? C.accent : C.dim),
                ),
            ]),
            const Spacer(),
            for (final row in [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              [s.flag('bio') ? 'bio' : '', '0', '⌫'],
            ])
              Row(children: [for (final k in row) key(k)]),
            const SizedBox(height: 20),
          ]),
        ),
      )),
    );
  }
}
