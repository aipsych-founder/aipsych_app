// lib/screens/chat_screen.dart
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../styles.dart';
import '../widgets/voice_orb.dart';
import '../widgets/chat_message.dart';
import '../services/realtime_webview.dart';
import 'package:http/http.dart' as http;

class MessageModel {
  final String id;
  final String text;
  final bool fromAI;
  MessageModel({required this.id, required this.text, required this.fromAI});
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final List<MessageModel> _messages = [
    MessageModel(id: '1', text: 'Hello — I am here with you. How are you feeling today?', fromAI: true),
  ];

  late final RealtimeWebViewController _realtimeBridge;
  StreamSubscription<Map<String, dynamic>>? _eventsSub;
  bool _isListening = false;

  // set your ngrok url here (no :3001)
  final String _serverBase = "https://a2a202e1a62e.ngrok-free.app";

  @override
  void initState() {
    super.initState();
    _realtimeBridge = RealtimeWebViewController();

    // subscribe to webview events
    _eventsSub = _realtimeBridge.events.listen((map) {
      final ev = map['event'] ?? 'unknown';
      if (ev == 'data') {
        final payload = map['payload'];
        // common shapes: {partial: "..."} or {text: "...", final: true}
        if (payload is Map) {
          final partial = payload['partial'];
          final text = payload['text'];
          final isFinal = payload['final'] == true || payload['done'] == true;
          if (partial != null) {
            _appendPartialUserText(partial.toString());
          } else if (text != null) {
            if (isFinal) {
              _appendFinalAIText(text.toString());
            } else {
              _appendPartialUserText(text.toString());
            }
          } else {
            // fallback
            _appendPartialUserText(jsonEncode(payload));
          }
        } else {
          _appendPartialUserText(payload?.toString() ?? '');
        }
      } else if (ev == 'ai_audio_started') {
        // optionally show "AI speaking" indicator (we add a message)
        setState(() {
          _messages.add(MessageModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              text: '[AI speaking...]',
              fromAI: true));
        });
      } else if (ev == 'status') {
        debugPrint('status: ${map['message']}');
      } else if (ev == 'error') {
        debugPrint('error: ${map['message']}');
      } else if (ev == 'stopped') {
        debugPrint('event stopped received');
        setState(() => _isListening = false);
      } else {
        debugPrint('other event: $ev -> $map');
      }
    });
  }

  void _appendPartialUserText(String txt) {
    setState(() {
      if (_messages.isNotEmpty && !_messages.last.fromAI) {
        _messages.last = MessageModel(id: _messages.last.id, text: txt, fromAI: false);
      } else {
        _messages.add(MessageModel(id: DateTime.now().millisecondsSinceEpoch.toString(), text: txt, fromAI: false));
      }
    });
  }

  void _appendFinalAIText(String txt) {
    setState(() {
      // remove any "[AI speaking...]" placeholder if present
      if (_messages.isNotEmpty && _messages.last.fromAI && _messages.last.text == '[AI speaking...]') {
        _messages.removeLast();
      }
      _messages.add(MessageModel(id: DateTime.now().millisecondsSinceEpoch.toString(), text: txt, fromAI: true));
    });
  }

  Future<bool> ensureMicPermission() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) return true;
    final res = await Permission.microphone.request();
    return res.isGranted;
  }

  Future<void> _startRealtime() async {
    if (_isListening) return;

    // Optimistically show listening state immediately for UX feedback
    setState(() { _isListening = true; });
    debugPrint('Attempting to start realtime session...');

    final ok = await ensureMicPermission();
    if (!ok) {
      debugPrint('Microphone permission denied');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone permission required.')));
      setState(() { _isListening = false; });
      return;
    }

    try {
      await _realtimeBridge.start(_serverBase);
      debugPrint('Realtime started successfully');
      setState(() { _isListening = true; });
    } catch (e) {
      debugPrint('start error: $e');
      // revert UI if start failed
      setState(() { _isListening = false; });
    }
  }

  Future<void> _stopRealtime() async {
    // immediate visual feedback
    setState(() { _isListening = false; });
    debugPrint('Stopping realtime session...');
    try {
      await _realtimeBridge.stop();
      debugPrint('Realtime stopped');
    } catch (e) {
      debugPrint('stop error: $e');
    } finally {
      setState(() { _isListening = false; });
    }
  }

  // send plain text to your server text endpoint and display reply
  Future<void> _sendText() async {
    final t = _textController.text.trim();
    if (t.isEmpty) return;
    setState(() {
      _messages.add(MessageModel(id: Random().nextInt(1<<32).toString(), text: t, fromAI: false));
      _textController.clear();
    });

    try {
      final resp = await http.post(
        Uri.parse('$_serverBase/api/psych'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': t}),
      );
      if (resp.statusCode == 200) {
        final j = jsonDecode(resp.body);
        final reply = j['reply'] ?? j['response'] ?? j['text'] ?? 'I am here with you.';
        _appendFinalAIText(reply.toString());
      } else {
        _appendFinalAIText('Server error: ${resp.statusCode}');
      }
    } catch (e) {
      _appendFinalAIText('Network error: $e');
    }
  }

  @override
  void dispose() {
    _eventsSub?.cancel();
    _realtimeBridge.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double orbAreaHeight = 220.0;
    final double inputBarHeight = 64.0;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFFCADFF3), Color(0xFFD6CFF7), Color(0xFFBEE7D4)],
                stops: [0.0, 0.52, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
                    children: [
                      IconButton(onPressed: () {}, icon: const Icon(Icons.settings_rounded, color: Colors.white70)),
                      const Spacer(),
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('AIPsych', style: aipTitle),
                        const SizedBox(height: 2),
                        Text('Your mindful AI companion', style: aipSubtitle),
                      ]),
                      const Spacer(flex: 2),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(builder: (context, constraints) {
                    final availableHeight = constraints.maxHeight - orbAreaHeight;
                    return ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: availableHeight),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: ListView.builder(
                          itemCount: _messages.length,
                          padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                          itemBuilder: (context, i) {
                            final m = _messages[i];
                            return ChatMessageCard(message: m);
                          },
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          // bottom fixed input + orb
          Positioned(left:0, right:0, bottom:0,
            child: SafeArea(top:false, child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 28.0),
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                height: inputBarHeight,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withOpacity(0.04))),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(color: Colors.white70),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendText(),
                      decoration: const InputDecoration.collapsed(hintText: 'Type if you prefer…', hintStyle: TextStyle(color: Colors.white38)),
                    ),
                  ),
                  GestureDetector(onTap: _sendText, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: LinearGradient(colors: [Colors.white.withOpacity(0.06), Colors.white.withOpacity(0.03)], begin: Alignment.topLeft, end: Alignment.bottomRight), border: Border.all(color: Colors.white.withOpacity(0.03))), child: const Icon(Icons.send_rounded, color: Colors.white70, size: 20))),
                ]),
              ),
              const SizedBox(height: 18),
              SizedBox(height: 142, child: Center(child: GestureDetector(
                onLongPressStart: (_) {
                  debugPrint('LONG PRESS START');
                  _startRealtime();
                },
                onLongPressEnd: (_) {
                  debugPrint('LONG PRESS END');
                  _stopRealtime();
                },
                onTap: () {
                  debugPrint('ORB TAP (toggle)');
                  if (!_isListening) _startRealtime();
                  else _stopRealtime();
                },
                child: VoiceOrb(isListening: _isListening),
              ))),
              const SizedBox(height: 10),
            ])),
          ),

          // Offstage InAppWebView widget
          Positioned.fill(child: Offstage(offstage: true, child: _realtimeBridge.buildWebView())),
        ],
      ),
    );
  }
}
