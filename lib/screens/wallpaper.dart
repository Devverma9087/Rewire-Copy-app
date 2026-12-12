import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../content.dart';
import '../native.dart';
import '../store.dart';
import '../ui.dart';

/// Builds a motivational wallpaper and sets it on the home and/or lock screen.
class WallpaperScreen extends StatefulWidget {
  const WallpaperScreen({super.key});
  @override
  State<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends State<WallpaperScreen> {
  final key = GlobalKey();
  int bg = 0, quote = 0;
  bool showStreak = true;
  bool busy = false;
  late final TextEditingController custom;

  static const backgrounds = [
    [Color(0xFF1B1446), Color(0xFF0B2B33)],
    [Color(0xFF0E1222), Color(0xFF2B1C3D)],
    [Color(0xFF0F2027), Color(0xFF2C5364)],
    [Color(0xFF232526), Color(0xFF414345)],
    [Color(0xFF3A1C71), Color(0xFFD76D77)],
    [Color(0xFF134E5E), Color(0xFF71B280)],
  ];

  @override
  void initState() {
    super.initState();
    final reasons = Store.I.strings('reasons');
    custom = TextEditingController(text: reasons.isNotEmpty ? reasons.first : '');
  }

  List<String> get texts => [...quotes, if (custom.text.trim().isNotEmpty) custom.text.trim()];

  Future<void> _apply(int which) async {
    setState(() => busy = true);
    try {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final screen = MediaQuery.of(context).size;
      final ratio = MediaQuery.of(context).devicePixelRatio * screen.width / boundary.size.width;
      final img = await boundary.toImage(pixelRatio: ratio);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      final ok = await Native.setWallpaper(data!.buffer.asUint8List(), which);
      if (mounted) toast(context, ok ? 'Wallpaper set ✨' : 'Could not set the wallpaper');
    } catch (_) {
      if (mounted) toast(context, 'Could not set the wallpaper');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = texts[quote % texts.length];
    final screen = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(title: const Text('Wallpaper maker')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              width: 230,
              height: 230 * screen.height / screen.width,
              child: RepaintBoundary(
                key: key,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgrounds[bg]),
                  ),
                  padding: const EdgeInsets.all(22),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Spacer(flex: 3),
                    if (showStreak) ...[
                      Text('${Store.I.streakDays}', style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w900, color: Colors.white, height: 1)),
                      const Text('DAYS STRONG', style: TextStyle(fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800, color: Colors.white70)),
                      const SizedBox(height: 18),
                    ],
                    Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w700, color: Colors.white)),
                    const Spacer(flex: 2),
                    const Text('⛰  steadfast', style: TextStyle(fontSize: 9, letterSpacing: 1.5, color: Colors.white38)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        label('Background'),
        const SizedBox(height: 8),
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < backgrounds.length; i++)
              GestureDetector(
                onTap: () => setState(() => bg = i),
                child: Container(
                  width: 46,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: backgrounds[i]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: bg == i ? C.mint : Colors.transparent, width: 2.5),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: label('Text')),
          IconButton(onPressed: () => setState(() => quote = (quote - 1 + texts.length) % texts.length), icon: const Icon(Icons.chevron_left, color: C.sub)),
          IconButton(onPressed: () => setState(() => quote++), icon: const Icon(Icons.chevron_right, color: C.sub)),
        ]),
        TextField(
          controller: custom,
          decoration: const InputDecoration(hintText: 'Your own words (optional)'),
          onChanged: (_) => setState(() => quote = texts.length - 1),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show my streak'),
          value: showStreak,
          onChanged: (v) => setState(() => showStreak = v),
        ),
        const SizedBox(height: 6),
        if (busy)
          const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
        else ...[
          Btn('Set as home screen', onTap: () => _apply(1)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Btn('Lock screen', color: C.card2, onTap: () => _apply(2))),
            const SizedBox(width: 8),
            Expanded(child: Btn('Both', color: C.card2, onTap: () => _apply(3))),
          ]),
        ],
      ]),
    );
  }
}
