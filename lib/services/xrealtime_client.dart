// lib/services/realtime_client.dart
import 'dart:convert';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;

typedef TranscriptCallback = void Function(String text);
typedef ConnectedCallback = void Function();
typedef RemoteStreamCallback = void Function(MediaStream stream);

class RealtimeClient {
  final String serverBase;
  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  RTCDataChannel? _dataChannel;

  TranscriptCallback? onTranscript;
  ConnectedCallback? onConnected;
  ConnectedCallback? onDisconnected;
  RemoteStreamCallback? onRemoteStream;

  RealtimeClient({
    required this.serverBase,
    this.onTranscript,
    this.onConnected,
    this.onDisconnected,
    this.onRemoteStream,
  });

  Future<Map<String, dynamic>> _createSession() async {
    final url = Uri.parse('$serverBase/session');
    final resp = await http.post(url, headers: {'Content-Type': 'application/json'}, body: jsonEncode({}));
    if (resp.statusCode != 200) throw Exception('session failed: ${resp.statusCode} ${resp.body}');
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<void> start() async {
    final session = await _createSession();
    final sessionId = session['sessionId'] as String?;
    if (sessionId == null) throw Exception('sessionId missing');

    final config = <String, dynamic>{
      'iceServers': [
        {'urls': ['stun:stun.l.google.com:19302']}
      ]
    };
    _pc = await createPeerConnection(config);

    _pc!.onDataChannel = (channel) {
      _dataChannel = channel;
      _dataChannel!.onMessage = (msg) => _handleDataMessage(msg.text);
    };

    _dataChannel ??= await _pc!.createDataChannel('oai-events', RTCDataChannelInit());
    _dataChannel!.onMessage = (msg) => _handleDataMessage(msg.text);

    // local audio
    // local audio (null-safe)
final mediaConstraints = <String, dynamic>{'audio': true, 'video': false};
_localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
final local = _localStream!; // non-null local reference
for (final t in local.getAudioTracks()) {
  await _pc!.addTrack(t, local);
}


    _pc!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        final remote = event.streams[0];
        if (onRemoteStream != null) onRemoteStream!(remote);
      }
    };

    final offer = await _pc!.createOffer();
    await _pc!.setLocalDescription(offer);

    final negotiateUrl = Uri.parse('$serverBase/negotiate');
    final negotiateResp = await http.post(
      negotiateUrl,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'sessionId': sessionId, 'sdp': offer.sdp}),
    );

    if (negotiateResp.statusCode != 200) {
      throw Exception('negotiate failed: ${negotiateResp.statusCode} ${negotiateResp.body}');
    }

    final body = jsonDecode(negotiateResp.body) as Map<String, dynamic>;
    final answerSdp = body['answerSdp'] as String?;
    if (answerSdp == null) throw Exception('answerSdp missing');

    await _pc!.setRemoteDescription(RTCSessionDescription(answerSdp, 'answer'));

    if (onConnected != null) onConnected!();
  }

  Future<void> stop() async {
    try {
      await _localStream?.dispose();
      await _dataChannel?.close();
      await _pc?.close();
    } catch (e) {}
    _localStream = null;
    _dataChannel = null;
    _pc = null;
    if (onDisconnected != null) onDisconnected!();
  }

  void _handleDataMessage(String data) {
    try {
      final parsed = jsonDecode(data);
      if (parsed is Map<String, dynamic>) {
        if (parsed['type'] == 'transcript' || parsed['text'] != null || parsed['partial'] != null) {
          final txt = parsed['text'] ?? parsed['partial'] ?? '';
          if (txt.isNotEmpty && onTranscript != null) onTranscript!(txt as String);
          return;
        }
        final extracted = _extractTextFromMap(parsed);
        if (extracted != null && onTranscript != null) onTranscript!(extracted);
        return;
      }
    } catch (e) {
      // not json
    }
    if (onTranscript != null) onTranscript!(data);
  }

  String? _extractTextFromMap(Map m) {
    for (final k in ['text', 'partial', 'content', 'transcript']) {
      if (m.containsKey(k) && m[k] is String) return m[k] as String;
    }
    return null;
  }
}
