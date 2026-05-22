import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/chat_message_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/repository/messaging_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';

class ChatThreadView extends ConsumerStatefulWidget {
  static const routePath = '/messages/thread';
  final ConversationModel conversation;
  const ChatThreadView({super.key, required this.conversation});

  @override
  ConsumerState<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends ConsumerState<ChatThreadView> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<ChatMessageModel> _messages = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  int get _otherUserId => widget.conversation.userId;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _subscribeToWs();
    _openChat();
  }

  @override
  void dispose() {
    _closeChat();
    _wsSub?.cancel();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── Backend ────────────────────────────────────────────────────────────

  Future<void> _loadHistory() async {
    final repo = MessagingRepository(dio: ref.read(dioProvider));
    final result = await repo.getHistory(_otherUserId);
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _isLoading = false;
        _error = f.message;
      }),
      (msgs) {
        setState(() {
          _isLoading = false;
          _messages
            ..clear()
            ..addAll(msgs);
        });
        _scrollToBottom(animated: false);
        _markThreadRead();
      },
    );
  }

  void _openChat() =>
      ref.read(wsServiceProvider).send({'type': 'open_chat', 'chat_with': _otherUserId});

  void _closeChat() =>
      ref.read(wsServiceProvider).send({'type': 'close_chat', 'chat_with': _otherUserId});

  void _markThreadRead() {
    final threadUnread =
        ref.read(conversationsProvider.notifier).threadUnread(_otherUserId);
    ref.read(conversationsProvider.notifier).markThreadRead(_otherUserId);
    if (threadUnread > 0) {
      ref.read(chatUnreadProvider.notifier).clearThread(threadUnread);
    }
  }

  void _subscribeToWs() {
    _wsSub = ref.read(wsServiceProvider).events.listen((event) {
      if (event['type'] != 'chat_message') return;
      final msgData = event['message'] as Map<String, dynamic>?;
      if (msgData == null) return;
      final msg = ChatMessageModel.fromJson(msgData);
      if (msg.senderId != _otherUserId && msg.recipientId != _otherUserId) return;
      if (!mounted) return;
      final myId = ref.read(authProvider).whenOrNull(data: (u) => u?.id);
      setState(() {
        if (msg.senderId == myId) {
          // Replace optimistic bubble with server-confirmed message.
          _messages.removeWhere((m) => m.isPending && m.content == msg.content);
        }
        _messages.add(msg);
      });
      _scrollToBottom();
    });
  }

  // ── Send ───────────────────────────────────────────────────────────────

  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    final myId =
        ref.read(authProvider).whenOrNull(data: (u) => u?.id) ?? 0;
    final optimistic = ChatMessageModel(
      id: DateTime.now().millisecondsSinceEpoch,
      senderId: myId,
      senderEmail: '',
      recipientId: _otherUserId,
      content: text,
      messageType: 'text',
      timestamp: DateTime.now(),
      isRead: false,
      isPending: true,
    );
    setState(() => _messages.add(optimistic));
    _textCtrl.clear();
    ref.read(wsServiceProvider).send({
      'type': 'chat_message',
      'recipient_id': _otherUserId,
      'content': text,
      'message_type': 'text',
    });
    _scrollToBottom();
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final max = _scrollCtrl.position.maxScrollExtent;
      if (animated) {
        _scrollCtrl.animateTo(max,
            duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
      } else {
        _scrollCtrl.jumpTo(max);
      }
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final myId =
        ref.watch(authProvider).whenOrNull(data: (u) => u?.id) ?? 0;
    final isConnected =
        ref.watch(Provider((ref) => ref.watch(wsServiceProvider).isConnected));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _ChatAppBar(
        conversation: widget.conversation,
        isConnected: isConnected,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary, strokeWidth: 2))
                : _error != null
                    ? Center(
                        child: Text(_error!,
                            style:
                                const TextStyle(color: AppColors.textMuted)))
                    : _MessageList(
                        messages: _messages,
                        myId: myId,
                        scrollController: _scrollCtrl,
                      ),
          ),
          _InputBar(controller: _textCtrl, onSend: _send),
        ],
      ),
    );
  }
}

// ── App bar ───────────────────────────────────────────────────────────────────

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final ConversationModel conversation;
  final bool isConnected;
  const _ChatAppBar({required this.conversation, required this.isConnected});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            _MiniAvatar(initials: conversation.initials),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.userFullName,
                    style: const TextStyle(
                        color: AppColors.black87,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    isConnected ? 'Online' : 'Connecting...',
                    style: TextStyle(
                      fontSize: 11,
                      color: isConnected
                          ? AppColors.primary
                          : AppColors.grey400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _MiniAvatar extends StatelessWidget {
  final String initials;
  const _MiniAvatar({required this.initials});

  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
            color: AppColors.primaryDark, shape: BoxShape.circle),
        child: Center(
          child: Text(initials,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ),
      );
}

// ── Message list ──────────────────────────────────────────────────────────────

class _MessageList extends StatelessWidget {
  final List<ChatMessageModel> messages;
  final int myId;
  final ScrollController scrollController;
  const _MessageList(
      {required this.messages,
      required this.myId,
      required this.scrollController});

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return const Center(
        child: Text('No messages yet. Say hello!',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      itemCount: messages.length,
      itemBuilder: (_, i) {
        final msg = messages[i];
        final isMine = msg.senderId == myId;
        final showDate = i == 0 ||
            !_sameDay(messages[i - 1].timestamp, msg.timestamp);
        return Column(
          children: [
            if (showDate) _DateSeparator(date: msg.timestamp),
            _Bubble(message: msg, isMine: isMine),
          ],
        );
      },
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  const _DateSeparator({required this.date});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final diff = now.difference(date).inDays;
    final label = diff == 0
        ? 'Today'
        : diff == 1
            ? 'Yesterday'
            : DateFormat('MMM d, yyyy').format(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.grey200)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(label,
                style:
                    const TextStyle(color: AppColors.grey500, fontSize: 11)),
          ),
          const Expanded(child: Divider(color: AppColors.grey200)),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;
  const _Bubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? AppColors.primaryDark : AppColors.grey100,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.content,
              style: TextStyle(
                  color: isMine ? Colors.white : AppColors.black87,
                  fontSize: 14),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('h:mm a').format(message.timestamp.toLocal()),
                  style: TextStyle(
                    color: isMine
                        ? Colors.white.withValues(alpha: 0.65)
                        : AppColors.grey500,
                    fontSize: 10,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isPending
                        ? Icons.access_time_rounded
                        : Icons.done_all_rounded,
                    size: 12,
                    color: message.isPending ? Colors.white54 : Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _InputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.grey200)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: controller,
                  maxLines: 4,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Message...',
                    hintStyle: TextStyle(color: AppColors.grey500, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                    isDense: true,
                  ),
                  onSubmitted: (_) => onSend(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onSend,
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primaryDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
