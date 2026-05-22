import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/repository/messaging_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';

// ── Chat unread count ─────────────────────────────────────────────────────────

class ChatUnreadNotifier extends Notifier<int> {
  @override
  int build() {
    _load();
    _listenWs();
    return 0;
  }

  void _load() async {
    final repo = MessagingRepository(dio: ref.read(dioProvider));
    final result = await repo.getUnreadCount();
    result.fold((_) {}, (count) => state = count);
  }

  void _listenWs() {
    ref.read(wsServiceProvider).events.listen((event) {
      final type = event['type'] as String? ?? '';
      if (type == 'unread_counts_updated' || type == 'chat_message') {
        final total = event['total_unread_count'] as int?;
        if (total != null) state = total;
      }
    });
  }

  void clearThread(int threadUnread) {
    state = (state - threadUnread).clamp(0, 99999);
  }
}

final chatUnreadProvider =
    NotifierProvider<ChatUnreadNotifier, int>(ChatUnreadNotifier.new);

// ── Conversation list ─────────────────────────────────────────────────────────

class ConversationsNotifier
    extends Notifier<AsyncValue<List<ConversationModel>>> {
  @override
  AsyncValue<List<ConversationModel>> build() {
    _fetch();
    _listenWs();
    return const AsyncValue.loading();
  }

  Future<void> _fetch() async {
    state = const AsyncValue.loading();
    final repo = MessagingRepository(dio: ref.read(dioProvider));
    final result = await repo.getConversations();
    state = result.fold(
      (f) => AsyncValue.error(f.message, StackTrace.empty),
      AsyncValue.data,
    );
  }

  void _listenWs() {
    ref.read(wsServiceProvider).events.listen((event) {
      if (event['type'] == 'chat_message') _fetch();
    });
  }

  Future<void> refresh() => _fetch();

  void markThreadRead(int userId) {
    state.whenData((list) {
      state = AsyncValue.data(list
          .map((c) => c.userId == userId ? c.copyWith(unreadCount: 0) : c)
          .toList());
    });
  }

  /// Returns the unread count for a specific thread (0 if not found).
  int threadUnread(int userId) {
    return state.whenOrNull(
          data: (list) {
            try {
              return list
                  .firstWhere((c) => c.userId == userId)
                  .unreadCount;
            } catch (_) {
              return 0;
            }
          },
        ) ??
        0;
  }
}

final conversationsProvider = NotifierProvider<ConversationsNotifier,
    AsyncValue<List<ConversationModel>>>(ConversationsNotifier.new);
