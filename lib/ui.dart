import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF0E1222);
  static const nav = Color(0xFF12172B);
  static const card = Color(0xFF1A2036);
  static const card2 = Color(0xFF252C4A);
  static const dim = Color(0xFF2C3354);
  static const accent = Color(0xFF7C5CFF);
  static const mint = Color(0xFF22D3A6);
  static const danger = Color(0xFFFF5A6A);
  static const warn = Color(0xFFFFB84D);
  static const gold = Color(0xFFFFD166);
  static const text = Color(0xFFF2F4FF);
  static const sub = Color(0xFF8E96B8);
}

ThemeData appTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: C.accent, brightness: Brightness.dark)
        .copyWith(primary: C.accent, secondary: C.mint, surface: C.card, error: C.danger),
    appBarTheme: const AppBarTheme(backgroundColor: C.bg, elevation: 0, scrolledUnderElevation: 0, centerTitle: false),
    dialogTheme: const DialogThemeData(backgroundColor: C.card),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: C.card, showDragHandle: true),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.card2, contentTextStyle: TextStyle(color: C.text)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card2,
      hintStyle: const TextStyle(color: C.sub),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : C.sub),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.accent : C.card2),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: C.accent, thumbColor: C.accent, inactiveTrackColor: C.dim),
  );
}

class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final EdgeInsets margin;
  const Box({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = C.card, this.onTap,
      this.gradient, this.margin = const EdgeInsets.only(bottom: 12)});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(color: gradient == null ? color : null, gradient: gradient, borderRadius: BorderRadius.circular(22)),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

Text h1(String s) => Text(s, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: C.text));
Text h2(String s) => Text(s, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.text));
Text sub(String s, {TextAlign? align, double size = 13.5}) =>
    Text(s, textAlign: align, style: TextStyle(fontSize: size, color: C.sub, height: 1.35));
Text label(String s, {Color color = C.sub}) =>
    Text(s.toUpperCase(), style: TextStyle(fontSize: 11.5, letterSpacing: 1.1, fontWeight: FontWeight.w700, color: color));

class Btn extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final Color color;
  final Color fg;
  final bool outline;
  final bool small;
  const Btn(this.text, {super.key, this.onTap, this.color = C.accent, this.fg = C.text, this.outline = false, this.small = false});

  @override
  Widget build(BuildContext context) {
    final pad = small ? const EdgeInsets.symmetric(horizontal: 14, vertical: 9) : const EdgeInsets.symmetric(vertical: 15, horizontal: 18);
    final style = TextStyle(fontSize: small ? 13 : 15.5, fontWeight: FontWeight.w700, color: outline ? color : fg);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: outline ? Colors.transparent : (onTap == null ? C.card2 : color),
          border: outline ? Border.all(color: color, width: 1.5) : null,
          borderRadius: BorderRadius.circular(small ? 12 : 16),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(small ? 12 : 16),
          onTap: onTap,
          child: Padding(padding: pad, child: Center(widthFactor: small ? 1 : null, child: Text(text, style: style))),
        ),
      ),
    );
  }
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
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < options.length; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(color: i == selected ? C.accent : C.card2, borderRadius: BorderRadius.circular(20)),
              child: Text(options[i], style: TextStyle(color: i == selected ? C.text : C.sub, fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }
}

class ProgressLine extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const ProgressLine(this.value, {super.key, this.color = C.mint, this.height = 8});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(value: value.clamp(0, 1), minHeight: height, backgroundColor: C.dim, color: color),
    );
  }
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext context, String title, String msg, {String ok = 'OK', Color okColor = C.accent}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(msg, style: const TextStyle(color: C.sub, height: 1.4)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel', style: TextStyle(color: C.sub))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ok, style: TextStyle(color: okColor, fontWeight: FontWeight.w700))),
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
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel', style: TextStyle(color: C.sub))),
        TextButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700))),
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
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: child),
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
