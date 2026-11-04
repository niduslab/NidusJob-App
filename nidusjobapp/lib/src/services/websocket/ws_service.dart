import 'dart:async';
import 'dart:convert';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/auth_repository.dart';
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
  Timer? _pingTimer;

  // Tracks the currently open chat so open_chat can be re-sent after reconnect.
  int? _activeChatUserId;

  // Holds a chat id whose `close_chat` failed to reach the server (e.g. because
  // the socket was momentarily disconnected while the user was leaving the
  // chat screen). Re-flushed on the next successful reconnect so the server
  // never keeps a stale "chat is open" entry that would auto-mark incoming
  // messages as read.
  int? _pendingCloseChatUserId;

  static const _maxRetries = 20;
  static const _retryDelay = Duration(seconds: 3);
  static const _pingInterval = Duration(seconds: 30);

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
    _pingTimer?.cancel();
    _pingTimer = null;
    _channel?.sink.close();
    _channel = null;
  }

  void send(Map<String, dynamic> payload) {
    _trySend(payload);
  }

  /// Returns true if the payload was actually pushed onto the socket. Callers
  /// that carry read-state intent (open_chat / close_chat) inspect the result
  /// to decide whether to queue a retry.
  bool _trySend(Map<String, dynamic> payload) {
    final ch = _channel;
    if (ch == null) return false;
    try {
      ch.sink.add(jsonEncode(payload));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Enter a chat: remember state and tell the server. Re-sent on reconnect.
  void openChat(int userId) {
    _activeChatUserId = userId;
    // If we had a queued close for this same user, entering the chat again
    // supersedes it — the server will see the fresh open_chat next.
    if (_pendingCloseChatUserId == userId) {
      _pendingCloseChatUserId = null;
    }
    _trySend({'type': 'open_chat', 'chat_with': userId});
  }

  /// Leave a chat: clear state and tell the server. If the socket is down at
  /// this moment, remember the id so the close is re-flushed after reconnect
  /// — otherwise the server would keep the thread flagged as "open" and
  /// auto-read every subsequent incoming message.
  void closeChat() {
    final previous = _activeChatUserId;
    _activeChatUserId = null;
    if (previous == null) return;
    final ok = _trySend({'type': 'close_chat', 'chat_with': previous});
    if (!ok) {
      _pendingCloseChatUserId = previous;
    }
  }

  Future<void> _doConnect() async {
    if (!_active) return;
    final wsBase =
        dotenv.env['WS_BASE_URL'] ?? 'wss://backend.nidusjob.com';

    final httpBase =
        wsBase.replaceFirst('wss://', 'https://').replaceFirst('ws://', 'http://');

    try {
      final cookies =
          await _cookieJar!.loadForRequest(Uri.parse(httpBase));

      // README §1: prefer ?token= query param (Flutter-recommended), fall back
      // to Cookie header so the connection works even if the cookie name differs.
      final accessToken = cookies
          .where((c) => c.name == 'nidus_access')
          .map((c) => c.value)
          .firstOrNull;

      final wsUri = Uri.parse('$wsBase/ws/nidusjob/').replace(
        queryParameters: accessToken != null ? {'token': accessToken} : null,
      );

      final cookieHeader =
          cookies.map((c) => '${c.name}=${c.value}').join('; ');

      final channel = IOWebSocketChannel.connect(
        wsUri,
        headers: cookieHeader.isNotEmpty ? {'Cookie': cookieHeader} : null,
      );

      // Wait for the handshake so DNS/network failures land in the catch
      // below instead of surfacing as an unhandled exception, and so the
      // retry counter only resets after a real connection.
      await channel.ready;
      if (!_active) {
        channel.sink.close();
        return;
      }
      _channel = channel;

      _retryCount = 0;
      _channel!.stream.listen(
        _onRaw,
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
        cancelOnError: true,
      );

      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(_pingInterval, (_) => send({'type': 'ping'}));

      // After connect: request fresh counters, flush any dropped close_chat,
      // and re-open the active chat if any.
      //
      // `_activeChatUserId` is cleared on lifecycle paused/detached and on
      // dispose, so reconnects while backgrounded don't silently restore the
      // "chat is open" state on the server. `_pendingCloseChatUserId` covers
      // the opposite direction: if the user left the chat while the socket
      // was momentarily down, the close_chat that dispose tried to send was
      // dropped — re-send it now so the server stops auto-marking incoming
      // messages as read.
      Future.delayed(const Duration(milliseconds: 500), () {
        send({'type': 'get_unread_counts'});
        final pendingClose = _pendingCloseChatUserId;
        if (pendingClose != null && pendingClose != _activeChatUserId) {
          if (kDebugMode) {
            debugPrint('[WS] flush pending close_chat → user=$pendingClose');
          }
          _trySend({'type': 'close_chat', 'chat_with': pendingClose});
          _pendingCloseChatUserId = null;
        }
        if (_activeChatUserId != null) {
          if (kDebugMode) {
            debugPrint(
                '[WS] auto-restore open_chat → user=$_activeChatUserId');
          }
          _trySend({'type': 'open_chat', 'chat_with': _activeChatUserId});
        }
      });

      // Log without the query string — it carries the access token.
      if (kDebugMode) debugPrint('[WS] Connected to $wsBase/ws/nidusjob/');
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
    final closeCode = _channel?.closeCode;
    _pingTimer?.cancel();
    _pingTimer = null;
    _channel = null;

    if (kDebugMode) debugPrint('[WS] Disconnected (code: $closeCode)');

    if (closeCode == 4001) {
      // Auth failure — signal provider to refresh the token.
      _controller.add({'type': 'ws_auth_error'});
      return; // Do not retry blindly; the provider will reconnect after refresh.
    }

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

  // Handle 4001 auth errors: refresh token then reconnect.
  service.events.listen((event) {
    if (event['type'] == 'ws_auth_error') {
      final cookieJar = ref.read(cookieJarProvider);
      AuthRepository(dio: ref.read(dioProvider), cookieJar: cookieJar)
          .refreshAccessToken()
          .then((_) {
        if (ref.read(authProvider).whenOrNull(data: (u) => u) != null) {
          service._active = false; // allow re-entry into connect()
          service.connect(cookieJar);
        }
      });
    }
  });

  ref.onDispose(service.disconnect);
  return service;
});
