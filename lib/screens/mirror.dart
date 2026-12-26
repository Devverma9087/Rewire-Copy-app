import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../store.dart';
import '../ui.dart';

/// Front-camera "mirror": look yourself in the eye before acting on an urge.
class MirrorScreen extends StatefulWidget {
  const MirrorScreen({super.key});
  @override
  State<MirrorScreen> createState() => _MirrorScreenState();
}

class _MirrorScreenState extends State<MirrorScreen> {
  CameraController? _c;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      Store.I.suppressLockUntil = nowMs() + 60000;
      final cams = await availableCameras();
      if (cams.isEmpty) throw 'No camera found';
      final front = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final c = CameraController(front, ResolutionPreset.medium, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        c.dispose();
        return;
      }
      setState(() => _c = c);
    } catch (e) {
      if (mounted) setState(() => _error = 'Camera not available. Allow camera access in Android settings to use the mirror.');
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (c != null && c.value.isInitialized)
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: c.value.previewSize?.height ?? 300,
              height: c.value.previewSize?.width ?? 400,
              child: CameraPreview(c),
            ),
          )
        else
          Center(child: _error != null ? Padding(padding: const EdgeInsets.all(30), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.4))) : const CircularProgressIndicator()),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xAA000000), Colors.transparent, Colors.transparent, Color(0xDD000000)], stops: [0, .25, .6, 1]),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Look yourself in the eye.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w400, color: Colors.white)),
              const SizedBox(height: 6),
              Text('This person has stayed clean for ${fmtDur(Store.I.streakMs)}. Is giving in what they really want?',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: Colors.white70, height: 1.4)),
              const Spacer(),
              Btn("I've got this", color: Colors.white, fg: Colors.black, onTap: () => Navigator.pop(context)),
            ]),
          ),
        ),
      ]),
    );
  }
}
