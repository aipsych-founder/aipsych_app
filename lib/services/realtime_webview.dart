// lib/services/realtime_webview.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// RealtimeWebViewController for flutter_inappwebview v6.x
/// - Builds the InAppWebView widget (use buildWebView() in the widget tree)
/// - Adds a JavaScript handler 'Flutter' to receive messages from the page
/// - Exposes start(serverBase) / stop()
class RealtimeWebViewController {
  final StreamController<Map<String, dynamic>> _events = StreamController.broadcast();
  Stream<Map<String, dynamic>> get events => _events.stream;

  InAppWebViewController? controller;
  bool _loaded = false;

  RealtimeWebViewController();

  /// Build the InAppWebView widget. Place this in your widget tree (offstage).
  Widget buildWebView() {
    return InAppWebView(
      initialFile: "assets/realtime_client.html",
      initialOptions: InAppWebViewGroupOptions(
        android: AndroidInAppWebViewOptions(
          // keep defaults; do not pass unknown named params
        ),
        crossPlatform: InAppWebViewOptions(
          javaScriptEnabled: true,
        ),
      ),
      onWebViewCreated: (c) {
        controller = c;

        // register JS handler named 'Flutter' (page will call callHandler('Flutter', ...))
        controller!.addJavaScriptHandler(handlerName: 'Flutter', callback: (args) {
          try {
            if (args.isEmpty) return;
            final String first = args.first?.toString() ?? '';
            final Map<String, dynamic> parsed = jsonDecode(first);
            _events.add(parsed);
          } catch (e) {
            // fallback: push raw
            _events.add({'event': 'raw', 'message': args});
          }
        });
      },
      onConsoleMessage: (controller, console) {
        // optional: forward console messages as events for debugging
        _events.add({'event': 'console', 'message': console.message});
      },
      androidOnPermissionRequest: (controller, origin, resources) async {
        // automatically grant mic/camera permission for the page
        return PermissionRequestResponse(resources: resources, action: PermissionRequestResponseAction.GRANT);
      },
      onLoadStop: (controller, uri) {
        _loaded = true;
        _events.add({'event': 'load_stop', 'uri': uri?.toString()});
      },
      onLoadError: (controller, uri, code, message) {
        _events.add({'event': 'load_error', 'code': code, 'message': message});
      },
      onReceivedServerTrustAuthRequest: (controller, challenge) async {
        return ServerTrustAuthResponse(action: ServerTrustAuthResponseAction.PROCEED);
      },
    );
  }

  /// Call startSession(serverBase) in the page
  Future<void> start(String serverBase) async {
    if (controller == null) throw Exception('WebView controller is not created yet.');
    final urlEsc = jsonEncode(serverBase);
    await controller!.evaluateJavascript(source: 'startSession($urlEsc);');
  }

  Future<void> stop() async {
    if (controller == null) return;
    await controller!.evaluateJavascript(source: 'stopSession();');
  }

  Future<void> dispose() async {
    await _events.close();
  }
}
