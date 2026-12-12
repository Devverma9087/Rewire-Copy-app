import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../store.dart';
import '../ui.dart';

/// AI coach using the Claude Messages API with the user's own API key (stored only on this phone).
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});
  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final s = Store.I;
  final input = TextEditingController();
  final scroll = ScrollController();
  bool sending = false;

  List<Map<String, dynamic>> get history => s.list('chat');

  String _system() {
    final reasons = s.strings('reasons');
    final trig = s.triggerCounts().entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return 'You are Steadfast Coach, a warm, direct and non-judgmental recovery coach inside a personal app that helps the user quit porn. '
        'Help them get through urges, understand triggers, recover from relapses without shame, and build a better routine. '
        'Keep replies short and practical (usually under 120 words), like a supportive friend texting back. '
        'Never shame the user. Never produce sexual content. If they mention self-harm or feeling unsafe, gently encourage contacting '
        'a local helpline or someone they trust. You may reply in Hindi or Hinglish if the user writes that way.\n\n'
        'What the app knows about the user:\n'
        '- Current streak: ${fmtDur(s.streakMs)}; best streak: ${fmtDur(s.bestMs)}; relapses logged: ${s.list('relapses').length}\n'
        '- Goal: ${s.goal} days\n'
        '- Main trigger from assessment: ${s.str('mainTrigger', 'unknown')}; danger time: ${s.str('riskTime', 'unknown')}\n'
        '- Most logged triggers: ${trig.take(3).map((e) => '${e.key} (${e.value})').join(', ').ifEmpty('none yet')}\n'
        '- Their reasons for quitting: ${reasons.isEmpty ? 'not written yet' : reasons.join('; ')}';
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? input.text).trim();
    if (text.isEmpty || sending) return;
    final key = s.str('aiKey');
    if (key.isEmpty) {
      await _askKey();
      if (s.str('aiKey').isEmpty) return;
    }
    input.clear();
    final h = history..add({'role': 'user', 'text': text});
    await s.saveList('chat', h);
    setState(() => sending = true);
    _toEnd();

    String reply;
    try {
      // Leave out failed replies; consecutive user messages are fine for the API.
      final ok = h.where((m) => m['error'] != true).toList();
      final msgs = ok.length > 30 ? ok.sublist(ok.length - 30) : ok;
      // The API needs the first message to be from the user.
      final start = msgs.indexWhere((m) => m['role'] == 'user');
      final res = await http
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'content-type': 'application/json',
              'x-api-key': s.str('aiKey'),
              'anthropic-version': '2026-10-21',
              'anthropic-beta': 'server-side-fallback-2026-07-01',
            },
            body: jsonEncode({
              'model': 'claude-opus-5-5',
              'max_tokens': 16000,
              'output_config': {'effort': 'low'},
              'fallbacks': 'default',
              'system': _system(),
              'messages': [
                for (final m in msgs.sublist(start < 0 ? 0 : start)) {'role': m['role'], 'content': m['text']},
              ],
            }),
          )
          .timeout(const Duration(seconds: 120));
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        final err = (body['error'] as Map?)?['message'] ?? 'HTTP ${res.statusCode}';
        reply = res.statusCode == 401 ? '⚠️ Your API key was rejected. Check it in the key settings (top right).' : '⚠️ $err';
      } else if (body['stop_reason'] == 'refusal') {
        reply = "I can't help with that one. Let's focus on getting you through this moment. What's going on right now?";
      } else {
        reply = (body['content'] as List)
            .where((b) => b is Map && b['type'] == 'text')
            .map((b) => (b as Map)['text'] as String)
            .join('\n')
            .trim();
        if (reply.isEmpty) reply = '…';
      }
    } catch (e) {
      reply = '⚠️ Could not reach the coach. Check your internet connection and try again.';
    }
    final h2 = history..add({'role': 'assistant', 'text': reply, 'error': reply.startsWith('⚠️')});
    // Don't keep failed exchanges in the conversation sent to the API.
    await s.saveList('chat', h2);
    if (mounted) setState(() => sending = false);
    _toEnd();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _askKey() async {
    final k = await showDialog<String>(
      context: context,
      builder: (c) {
        final ctl = TextEditingController(text: s.str('aiKey'));
        return AlertDialog(
          title: const Text('Anthropic API key'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            sub('The coach runs on Claude. Create an API key at console.anthropic.com → API keys, then paste it here. '
                'It is stored only on this phone and sent only to Anthropic. Usage is billed to your Anthropic account.'),
            const SizedBox(height: 12),
            TextField(controller: ctl, obscureText: true, decoration: const InputDecoration(hintText: 'sk-ant-...')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel', style: TextStyle(color: C.sub))),
            TextButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: const Text('Save')),
          ],
        );
      },
    );
    if (k != null) await s.setStr('aiKey', k);
  }

  @override
  Widget build(BuildContext context) {
    final h = history;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 8, 6),
        child: Row(children: [
          Expanded(child: h1('Coach')),
          IconButton(tooltip: 'API key', onPressed: _askKey, icon: const Icon(Icons.key_outlined, color: C.sub)),
          IconButton(
            tooltip: 'Clear chat',
            onPressed: h.isEmpty
                ? null
                : () async {
                    if (await confirm(context, 'Clear the conversation?', 'All coach messages will be deleted from this phone.', ok: 'Clear')) {
                      await s.saveList('chat', []);
                    }
                  },
            icon: const Icon(Icons.delete_outline, color: C.sub),
          ),
        ]),
      ),
      Expanded(
        child: h.isEmpty
            ? ListView(padding: const EdgeInsets.all(22), children: [
                const SizedBox(height: 20),
                const Center(child: Text('🤖', style: TextStyle(fontSize: 54))),
                const SizedBox(height: 12),
                Center(child: h2('Your AI recovery coach')),
                const SizedBox(height: 8),
                sub('Talk through an urge, a relapse, or a plan. The coach knows your streak, triggers and reasons.', align: TextAlign.center),
                if (s.str('aiKey').isEmpty) ...[
                  const SizedBox(height: 16),
                  Btn('Add API key', onTap: _askKey),
                ],
                const SizedBox(height: 22),
                for (final p in [
                  "I'm having a strong urge right now",
                  'I relapsed. How do I bounce back?',
                  'Help me plan my danger hours',
                  'Why is quitting so hard?',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Box(margin: EdgeInsets.zero, padding: const EdgeInsets.all(14), onTap: () => _send(p),
                        child: Text(p, style: const TextStyle(color: C.text, fontWeight: FontWeight.w600))),
                  ),
              ])
            : ListView.builder(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                itemCount: h.length + (sending ? 1 : 0),
                itemBuilder: (c, i) {
                  if (i == h.length) return const _Bubble(text: 'Typing…', me: false, faded: true);
                  return _Bubble(text: h[i]['text'].toString(), me: h[i]['role'] == 'user');
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: input,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Message your coach…'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: sending ? null : () => _send(),
              style: IconButton.styleFrom(backgroundColor: C.accent),
              icon: const Icon(Icons.arrow_upward, color: Colors.white),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final bool me, faded;
  const _Bubble({required this.text, required this.me, this.faded = false});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .8),
        decoration: BoxDecoration(
          color: me ? C.accent : C.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(me ? 18 : 4),
            bottomRight: Radius.circular(me ? 4 : 18),
          ),
        ),
        child: Opacity(
          opacity: faded ? .6 : 1,
          child: SelectableText(text, style: const TextStyle(fontSize: 15, height: 1.4, color: C.text)),
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String d) => isEmpty ? d : this;
}
