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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.I.init();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: C.nav,
  ));
  Native.refreshWidget();
  runApp(const SteadfastApp());
}

class SteadfastApp extends StatefulWidget {
  const SteadfastApp({super.key});
  @override
  State<SteadfastApp> createState() => _SteadfastAppState();
}

class _SteadfastAppState extends State<SteadfastApp> with WidgetsBindingObserver {
  final s = Store.I;
  late bool locked = s.str('pin').isNotEmpty;
  int pausedAt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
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
      title: 'Steadfast',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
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
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: tab, children: const [
          HomeScreen(),
          ProgressScreen(),
          JournalScreen(),
          CoachScreen(),
          MoreScreen(),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: C.nav,
        indicatorColor: C.accent.withValues(alpha: .25),
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progress'),
          NavigationDestination(icon: Icon(Icons.book_outlined), selectedIcon: Icon(Icons.book), label: 'Journal'),
          NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: 'Coach'),
          NavigationDestination(icon: Icon(Icons.menu), selectedIcon: Icon(Icons.menu_open), label: 'More'),
        ],
      ),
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
      final ok = await LocalAuthentication().authenticate(localizedReason: 'Unlock Steadfast');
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
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: k.isEmpty ? null : () => k == 'bio' ? _bio() : _key(k),
                  child: Center(
                    child: k == 'bio'
                        ? const Icon(Icons.fingerprint, size: 30, color: C.mint)
                        : Text(k, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: C.text)),
                  ),
                ),
              ),
            ),
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(children: [
            const Spacer(),
            const Text('⛰️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            h1('Steadfast'),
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
      ),
    );
  }
}
