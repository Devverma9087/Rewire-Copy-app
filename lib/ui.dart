import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'store.dart';

/// App palette. Every colour is a getter so it follows the current light/dark theme.
/// Don't use these inside `const` expressions.
class C {
  static bool dark = false;
  static Color _p(int light, int night) => Color(dark ? night : light);

  static Color get bg => _p(0xFFF6F7F3, 0xFF0B0E0C);
  static Color get bgWarm => _p(0xFFFBF1DC, 0xFF1C1A10);
  static Color get bgCool => _p(0xFFD6F0DF, 0xFF0E2618);

  /// Translucent card on top of the gradient backdrop.
  static Color get card => _p(0xC7FFFFFF, 0x12FFFFFF);
  static Color get card2 => _p(0x0D0B0E0C, 0x17FFFFFF);

  /// Opaque surface for dialogs and sheets.
  static Color get solid => _p(0xFFFCFDFB, 0xFF171B18);
  static Color get line => _p(0x1F0B0E0C, 0x26FFFFFF);
  static Color get dim => _p(0x1F0B0E0C, 0x26FFFFFF);

  /// Primary "ink": black in light mode, near-white in dark mode.
  static Color get accent => _p(0xFF0B0B0C, 0xFFF3F5F2);
  static Color get onAccent => _p(0xFFFFFFFF, 0xFF0B0E0C);

  static Color get mint => _p(0xFF0A7D22, 0xFF4CD07D);
  static Color get danger => _p(0xFFCF3F43, 0xFFFF7F7C);
  static Color get warn => _p(0xFF9A6200, 0xFFF2B45A);
  static Color get gold => _p(0xFF806600, 0xFFE8CF52);

  /// Text on top of mint / danger / warn / gold fills.
  static Color get onColor => _p(0xFFFFFFFF, 0xFF0B0E0C);

  static Color get text => _p(0xFF0B0B0C, 0xFFF3F5F2);
  static Color get sub => _p(0xFF5E6461, 0xFFA0A8A3);

  static Color on(Color c) => c == accent ? onAccent : (c == mint || c == danger || c == warn || c == gold) ? onColor : text;
}

/// Red -> orange -> yellow -> green, used by all the tick gauges.
Color ramp(double t) {
  const stops = [Color(0xFFE07478), Color(0xFFEBA063), Color(0xFFE2CB3C), Color(0xFF8DB83A), Color(0xFF1E9A3A)];
  final x = t.clamp(0.0, 1.0) * (stops.length - 1);
  final i = x.floor().clamp(0, stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], x - i)!;
}

/// Selected bottom tab, so any screen can jump to another one.
final shellTab = ValueNotifier<int>(0);

ThemeData appTheme() {
  final b = C.dark ? Brightness.dark : Brightness.light;
  final base = ThemeData(useMaterial3: true, brightness: b);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E9A3A), brightness: b).copyWith(
      primary: C.accent,
      onPrimary: C.onAccent,
      secondary: C.mint,
      onSecondary: C.onColor,
      surface: C.solid,
      onSurface: C.text,
      error: C.danger,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.solid,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: C.text),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: C.solid,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: C.dim,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.accent,
      contentTextStyle: TextStyle(color: C.onAccent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: C.mint, selectionHandleColor: C.mint, selectionColor: C.mint.withValues(alpha: .25)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card2,
      hintStyle: TextStyle(color: C.sub),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.onColor : C.sub),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.mint : C.card2),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.transparent : C.line),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: C.accent, thumbColor: C.accent, inactiveTrackColor: C.dim, activeTickMarkColor: Colors.transparent, inactiveTickMarkColor: Colors.transparent),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: C.mint),
  );
}

// ------------------------------------------------------------------ page chrome
/// Soft warm-to-mint gradient behind every screen.
class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-1, -.7),
            end: const Alignment(1, .8),
            colors: [C.bgWarm, C.bg, C.bgCool],
            stops: const [0, .42, 1],
          ),
        ),
        child: child,
      );
}

/// Round outlined icon button.
class CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? tip;
  const CircleBtn(this.icon, {super.key, this.onTap, this.size = 46, this.tip});

  @override
  Widget build(BuildContext context) {
    final w = Material(
      color: C.card,
      shape: CircleBorder(side: BorderSide(color: C.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: size, height: size, child: Icon(icon, size: size * .43, color: onTap == null ? C.sub : C.text)),
      ),
    );
    return tip == null ? w : Tooltip(message: tip!, child: w);
  }
}

/// Switches between light and dark mode.
class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});
  @override
  Widget build(BuildContext context) => CircleBtn(
        C.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        tip: C.dark ? 'Light mode' : 'Dark mode',
        onTap: () {
          HapticFeedback.selectionClick();
          Store.I.setStr('theme', C.dark ? 'light' : 'dark');
        },
      );
}

/// Header of the main tabs: title on the left, actions and the theme switch on the right.
class TopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  const TopBar(this.title, {super.key, this.subtitle, this.actions = const []});

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(fontSize: 25, height: 1.2, letterSpacing: -.4, color: C.text,
                    fontWeight: subtitle == null ? FontWeight.w400 : FontWeight.w600)),
            if (subtitle != null)
              Text(subtitle!, style: TextStyle(fontSize: 21, height: 1.3, letterSpacing: -.3, fontWeight: FontWeight.w300, color: C.text)),
          ]),
        ),
        for (final a in actions) Padding(padding: const EdgeInsets.only(left: 8), child: a),
        const SizedBox(width: 8),
        const ThemeButton(),
      ]);
}

/// A pushed screen with a round back button, centred title and optional trailing button.
class AppPage extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? trailing;
  const AppPage({super.key, required this.title, required this.body, this.trailing});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Backdrop(
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                child: Row(children: [
                  CircleBtn(Icons.arrow_back, tip: 'Back', onTap: () => Navigator.maybePop(context)),
                  Expanded(
                    child: Text(title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w300, letterSpacing: -.2, color: C.text)),
                  ),
                  trailing ?? const ThemeButton(),
                ]),
              ),
              Expanded(child: body),
            ]),
          ),
        ),
      );
}

/// Bottom padding that keeps list content clear of the floating navigation bar.
double navPad(BuildContext context) => MediaQuery.paddingOf(context).bottom + 20;

class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final EdgeInsets margin;
  const Box({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color, this.onTap,
      this.gradient, this.margin = const EdgeInsets.only(bottom: 10)});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(26);
    return Padding(
      padding: margin,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: gradient == null ? (color ?? C.card) : null,
            gradient: gradient,
            borderRadius: r,
            border: Border.all(color: C.dark ? const Color(0x14FFFFFF) : const Color(0xB3FFFFFF)),
          ),
          child: InkWell(borderRadius: r, onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      ),
    );
  }
}

/// Icon in a softly tinted circle.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const IconBadge(this.icon, {super.key, this.color, this.size = 42});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: (color ?? C.mint).withValues(alpha: .13)),
        child: Icon(icon, size: size * .48, color: color ?? C.mint),
      );
}

/// Small solid status tag ("High impact" style).
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
        child: Text(text, maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: C.on(color))),
      );
}

Text h1(String s) => Text(s, textAlign: TextAlign.start, style: TextStyle(fontSize: 26, height: 1.2, letterSpacing: -.4, fontWeight: FontWeight.w400, color: C.text));
Text h2(String s) => Text(s, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500, color: C.text));
Text sub(String s, {TextAlign? align, double size = 13.5}) =>
    Text(s, textAlign: align, style: TextStyle(fontSize: size, color: C.sub, height: 1.4));
Text label(String s, {Color? color}) => Text(s, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: color ?? C.sub));

class Btn extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final Color? color;
  final Color? fg;
  final IconData? icon;
  final bool outline;
  final bool small;
  const Btn(this.text, {super.key, this.onTap, this.color, this.fg, this.icon, this.outline = false, this.small = false});

  @override
  Widget build(BuildContext context) {
    final bgc = color ?? C.accent;
    final f = onTap == null ? C.sub : outline ? bgc : (fg ?? C.on(bgc));
    final r = BorderRadius.circular(small ? 14 : 20);
    final pad = small ? const EdgeInsets.symmetric(horizontal: 15, vertical: 10) : const EdgeInsets.symmetric(vertical: 17, horizontal: 18);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: outline ? Colors.transparent : (onTap == null ? C.card2 : bgc),
          border: outline ? Border.all(color: bgc.withValues(alpha: .5)) : null,
          borderRadius: r,
        ),
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(
            padding: pad,
            child: Center(
              widthFactor: small ? 1 : null,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: small ? 16 : 19, color: f), const SizedBox(width: 9)],
                Flexible(child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: small ? 13 : 15, fontWeight: FontWeight.w500, color: f))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Row of outlined tabs; the selected one is filled.
class Segments extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;
  const Segments({super.key, required this.options, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < options.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? (C.dark ? C.accent : Colors.white) : Colors.transparent,
                    border: Border.all(color: i == selected ? Colors.transparent : C.line),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(options[i],
                        style: TextStyle(fontSize: 13, fontWeight: i == selected ? FontWeight.w600 : FontWeight.w400,
                            color: i == selected ? const Color(0xFF0B0B0C) : C.sub)),
                  ),
                ),
              ),
            ),
          ),
      ]);
}

/// Single-select chips.
class ChoiceChips extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;
  const ChoiceChips({super.key, required this.options, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (var i = 0; i < options.length; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                color: i == selected ? C.accent : Colors.transparent,
                border: Border.all(color: i == selected ? C.accent : C.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(options[i], style: TextStyle(color: i == selected ? C.onAccent : C.text, fontSize: 13.5, fontWeight: FontWeight.w400)),
            ),
          ),
      ],
    );
  }
}

/// Horizontal bar made of thin ticks. Without a colour it uses the red-to-green ramp.
class ProgressLine extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;
  const ProgressLine(this.value, {super.key, this.color, this.height = 16});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _TickBarPainter(value.clamp(0.0, 1.0), color, C.dim)));
}

class _TickBarPainter extends CustomPainter {
  final double value;
  final Color? color;
  final Color empty;
  _TickBarPainter(this.value, this.color, this.empty);

  @override
  void paint(Canvas c, Size s) {
    const gap = 4.6;
    final n = (s.width / gap).floor();
    if (n < 2) return;
    final p = Paint()..strokeWidth = 2;
    for (var i = 0; i < n; i++) {
      final t = i / (n - 1);
      p.color = value > 0 && t <= value ? (color ?? ramp(t)) : empty;
      final x = 1 + t * (s.width - 2);
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
  }

  @override
  bool shouldRepaint(_TickBarPainter o) => o.value != value || o.color != color || o.empty != empty;
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext context, String title, String msg, {String ok = 'OK', Color? okColor}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(msg, style: TextStyle(color: C.sub, height: 1.4)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Cancel', style: TextStyle(color: C.sub))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ok, style: TextStyle(color: okColor ?? C.accent, fontWeight: FontWeight.w600))),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(BuildContext context, String title, {String hint = '', String initial = '', TextInputType? type, bool multi = false, bool obscure = false}) {
  final ctl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctl,
        autofocus: true,
        keyboardType: type,
        obscureText: obscure,
        maxLines: multi ? 6 : 1,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel', style: TextStyle(color: C.sub))),
        TextButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w600))),
      ],
    ),
  );
}

Future<T?> sheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(c).padding.bottom),
        child: child,
      ),
    ),
  );
}

String two(int n) => n.toString().padLeft(2, '0');

const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String fmtDate(int ms, {bool time = true}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final s = '${d.day} ${monthNames[d.month - 1].substring(0, 3)} ${d.year}';
  if (!time) return s;
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$s, $h:${two(d.minute)} ${d.hour < 12 ? 'AM' : 'PM'}';
}
