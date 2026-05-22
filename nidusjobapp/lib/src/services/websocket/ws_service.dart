import 'dart:async';
import 'dart:convert';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class WsService {
  WsService._();

  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  WebSocketChannel? _channel;
  PersistCookieJar? _cookieJar;
  bool _active = false;
  int _retryCount = 0;

  static const _maxRetries = 20;
  static const _retryDelay = Duration(seconds: 3);

  Stream<Map<String, dynamic>> get events => _controller.stream;
  bool get isConnected => _channel != null;

  Future<void> connect(PersistCookieJar cookieJar) async {
    if (_active) return;
    _active = true;
    _cookieJar = cookieJar;
    _retryCount = 0;
    await _doConnect();
  }

  void disconnect() {
    _active = false;
    _channel?.sink.close();
    _channel = null;
  }

  void send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _doConnect() async {
    if (!_active) return;
    final wsBase =
        dotenv.env['WS_BASE_URL'] ?? 'wss://backend.nidusjob.com';
    final wsUri = Uri.parse('$wsBase/ws/nidusjob/');

    // Derive the https: equivalent so the cookie jar can look up the right domain.
    final httpBase =
        wsBase.replaceFirst('wss://', 'https://').replaceFirst('ws://', 'http://');

    try {
      final cookies =
          await _cookieJar!.loadForRequest(Uri.parse(httpBase));
      final cookieHeader =
          cookies.map((c) => '${c.name}=${c.value}').join('; ');

      _channel = IOWebSocketChannel.connect(
        wsUri,
        headers: cookieHeader.isNotEmpty ? {'Cookie': cookieHeader} : null,
      );

      _retryCount = 0;
      _channel!.stream.listen(
        _onRaw,
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
        cancelOnError: true,
      );
      if (kDebugMode) debugPrint('[WS] Connected to $wsUri');
    } catch (e) {
      if (kDebugMode) debugPrint('[WS] Connect failed: $e');
      _channel = null;
      _scheduleReconnect();
    }
  }

  void _onRaw(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      _controller.add(data);
    } catch (_) {}
  }

  void _onDisconnected() {
    _channel = null;
    if (kDebugMode) debugPrint('[WS] Disconnected');
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!_active || _retryCount >= _maxRetries) return;
    _retryCount++;
    if (kDebugMode) debugPrint('[WS] Reconnecting in 3s (attempt $_retryCount)');
    Future.delayed(_retryDelay, _doConnect);
  }
}

// ── Riverpod provider ─────────────────────────────────────────────────────────

final wsServiceProvider = Provider<WsService>((ref) {
  final service = WsService._();

  // Auto-connect when logged in, disconnect on logout.
  ref.listen<AsyncValue<dynamic>>(authProvider, (_, next) {
    final isLoggedIn = next.whenOrNull(data: (u) => u) != null;
    if (isLoggedIn) {
      service.connect(ref.read(cookieJarProvider));
    } else {
      service.disconnect();
    }
  });

  // Handle auth state that is already resolved when the provider is first read.
  final authState = ref.read(authProvider);
  if (authState.whenOrNull(data: (u) => u) != null) {
    service.connect(ref.read(cookieJarProvider));
  }

  ref.onDispose(service.disconnect);
  return service;
});
