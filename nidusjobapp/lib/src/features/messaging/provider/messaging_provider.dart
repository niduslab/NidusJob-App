import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/blocked_user_model.dart';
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

  void refresh() => _load();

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
      (f) {
        if (kDebugMode) debugPrint('[Conversations] fetch failed: ${f.message}');
        return AsyncValue.error(f.message, StackTrace.empty);
      },
      (list) {
        if (kDebugMode) {
          debugPrint('[Conversations] fetch ok — ${list.length} items: '
              '${list.map((c) => '${c.userId}(${c.userFullName})').join(', ')}');
        }
        return AsyncValue.data(list);
      },
    );
  }

  void _listenWs() {
    ref.read(wsServiceProvider).events.listen((event) {
      if (event['type'] != 'chat_message') return;
      final msgData = event['message'] as Map<String, dynamic>?;
      if (msgData == null) return;

      // thread_user_id is the "other user" in the conversation.
      // Accept int or numeric-string just in case backend serialization differs.
      final threadUserIdRaw = event['thread_user_id'];
      final threadUserId = threadUserIdRaw is int
          ? threadUserIdRaw
          : int.tryParse(threadUserIdRaw?.toString() ?? '');
      if (threadUserId == null) return;

      // Only update when we have loaded data. If we're loading/errored,
      // the in-progress/next fetch will pick this up.
      final current = state;
      if (current is! AsyncData<List<ConversationModel>>) return;
      final list = current.value;

      final idx = list.indexWhere((c) => c.userId == threadUserId);
      if (idx == -1) {
        // Unknown partner — need a full refresh to pull them in.
        _fetch();
        return;
      }

      final threadUnread = (event['thread_unread_count'] as int?) ?? 0;
      final messageType = (msgData['message_type'] as String?) ?? 'text';
      final content = (msgData['content'] as String?) ?? '';
      final fileName = msgData['file_name'] as String?;
      final timestampStr = (msgData['timestamp'] as String?) ?? '';
      final timestamp = DateTime.tryParse(timestampStr) ?? DateTime.now();
      final myId =
          ref.read(authProvider).whenOrNull(data: (u) => u?.id);
      final senderId = msgData['sender_id'] as int?;

      final lastMessage =
          messageType == 'file' ? 'File: ${fileName ?? ''}' : content;
      final newUnread =
          senderId == myId ? list[idx].unreadCount : threadUnread;

      final updated = list[idx].copyWith(
        lastMessage: lastMessage,
        lastMessageTime: timestamp,
        unreadCount: newUnread,
      );

      state = AsyncValue.data([
        updated,
        ...list.where((c) => c.userId != threadUserId),
      ]);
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

// ── Blocked users ─────────────────────────────────────────────────────────────

/// Blocked-user list plus block / unblock actions. The server sends no event
/// when a block changes, so each action reloads the conversation list and
/// the unread count.
class BlockedUsersNotifier
    extends Notifier<AsyncValue<List<BlockedUserModel>>> {
  @override
  AsyncValue<List<BlockedUserModel>> build() {
    refresh();
    return const AsyncValue.loading();
  }

  MessagingRepository get _repo =>
      MessagingRepository(dio: ref.read(dioProvider));

  Future<void> refresh() async {
    final result = await _repo.getBlockedUsers();
    state = result.fold(
      (f) => AsyncValue.error(f.message, StackTrace.empty),
      AsyncValue.data,
    );
  }

  void _reloadChat() {
    ref.read(conversationsProvider.notifier).refresh();
    ref.read(chatUnreadProvider.notifier).refresh();
  }

  /// Returns null on success, or an error message.
  Future<String?> block(int userId) async {
    final result = await _repo.blockUser(userId);
    return result.fold((f) => f.message, (_) {
      _reloadChat();
      refresh();
      return null;
    });
  }

  /// Returns null on success, or an error message.
  Future<String?> unblock(int userId) async {
    final result = await _repo.unblockUser(userId);
    return result.fold((f) => f.message, (_) {
      state.whenData((list) => state = AsyncValue.data(
          list.where((u) => u.userId != userId).toList()));
      _reloadChat();
      return null;
    });
  }
}

final blockedUsersProvider = NotifierProvider<BlockedUsersNotifier,
    AsyncValue<List<BlockedUserModel>>>(BlockedUsersNotifier.new);
