import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/chat_message_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/repository/messaging_repository.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/plan_access.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/report_sheet.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/locked_feature_banner.dart';
import 'package:url_launcher/url_launcher.dart';

class ChatThreadView extends ConsumerStatefulWidget {
  static const routePath = '/messages/thread';
  final ConversationModel conversation;
  const ChatThreadView({super.key, required this.conversation});

  @override
  ConsumerState<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends ConsumerState<ChatThreadView>
    with WidgetsBindingObserver {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final List<ChatMessageModel> _messages = [];
  List<ChatMessageModel> _pinnedMessages = [];

  bool _isLoading = true;
  String? _error;
  bool _isTyping = false;
  bool _canSend = true;
  bool _isSendingFile = false;

  /// Set by the server's chat_error (USER_BLOCKED / MESSAGING_UNAVAILABLE) or
  /// by blocking from this screen. Null = chat is open.
  String? _lockMessage;

  /// True only when *I* blocked them, so Unblock is offered. Never offered
  /// for MESSAGING_UNAVAILABLE: the app must not reveal who blocked whom.
  bool _lockCanUnblock = false;

  ChatMessageModel? _replyingTo;
  ChatMessageModel? _editingMessage;

  StreamSubscription<Map<String, dynamic>>? _wsSub;
  Timer? _typingClearTimer;

  /// Kept in a field: `ref` can't be used in [dispose] (Riverpod 3 throws),
  /// and dispose must still send close_chat / typing-stopped.
  late final WsService _ws;

  int get _otherUserId => widget.conversation.userId;

  @override
  void initState() {
    super.initState();
    _ws = ref.read(wsServiceProvider);
    WidgetsBinding.instance.addObserver(this);
    _loadHistory();
    _subscribeToWs();
    _openChat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sendTypingStopped();
    _closeChat();
    _wsSub?.cancel();
    _typingClearTimer?.cancel();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── App lifecycle (§3.3: background → close_chat, resume → open_chat) ──
  //
  // `hidden` is included alongside `paused`/`detached` because on iOS the app
  // can enter `hidden` (visible but not in the foreground) without going all
  // the way to `paused` — treating it the same way ensures we stop being
  // "open" on the server whenever the chat screen isn't actually on-screen.

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _sendTypingStopped();
        _closeChat();
      case AppLifecycleState.resumed:
        _openChat();
      default:
        break;
    }
  }

  // ── Backend calls ──────────────────────────────────────────────────────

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
        _loadPinnedMessages();
      },
    );
  }

  Future<void> _loadPinnedMessages() async {
    final repo = MessagingRepository(dio: ref.read(dioProvider));
    final result = await repo.getPinnedMessages(_otherUserId);
    if (!mounted) return;
    result.fold((_) {}, (pinned) => setState(() => _pinnedMessages = pinned));
  }

  void _openChat() {
    if (kDebugMode) debugPrint('[Chat] open_chat → user=$_otherUserId');
    _ws.openChat(_otherUserId);
  }

  void _closeChat() {
    if (kDebugMode) debugPrint('[Chat] close_chat → user=$_otherUserId');
    _ws.closeChat();
  }

  void _markThreadRead() {
    final threadUnread =
        ref.read(conversationsProvider.notifier).threadUnread(_otherUserId);
    ref.read(conversationsProvider.notifier).markThreadRead(_otherUserId);
    if (threadUnread > 0) {
      ref.read(chatUnreadProvider.notifier).clearThread(threadUnread);
    }
  }

  // ── WebSocket ──────────────────────────────────────────────────────────

  void _subscribeToWs() {
    _wsSub = _ws.events.listen((event) {
      final type = event['type'] as String? ?? '';
      switch (type) {
        case 'chat_message':
          _handleNewMessage(event);
        case 'typing':
          _handleTyping(event);
        case 'message_edited':
          _handleMessageEdited(event);
        case 'messages_deleted':
          _handleMessagesDeleted(event);
        case 'message_pin_updated':
          _handlePinUpdated(event);
        case 'messages_seen':
          _handleMessagesSeen(event);
        case 'chat_error':
          _handleChatError(event);
      }
    });
  }

  void _handleNewMessage(Map<String, dynamic> event) {
    final msgData = event['message'] as Map<String, dynamic>?;
    if (msgData == null) return;
    final msg = ChatMessageModel.fromJson(msgData);
    if (msg.senderId != _otherUserId && msg.recipientId != _otherUserId) return;
    if (!mounted) return;
    final myId = ref.read(authProvider).whenOrNull(data: (u) => u?.id);
    setState(() {
      if (msg.senderId == myId) {
        // Reconcile the optimistic bubble with the server echo. File sends
        // are matched by name+size (content is empty), text sends by content.
        _messages.removeWhere((m) {
          if (!m.isPending) return false;
          if (m.isFile != msg.isFile) return false;
          if (msg.isFile) {
            return m.fileName == msg.fileName && m.fileSize == msg.fileSize;
          }
          return m.content == msg.content;
        });
      }
      _messages.add(msg);
    });
    _scrollToBottom();
  }

  void _handleTyping(Map<String, dynamic> event) {
    if (kDebugMode) debugPrint('[Chat] typing event: $event');

    // Accept int or numeric-string sender ids; try a couple of common keys.
    final rawSender = event['sender_id'] ?? event['user_id'] ?? event['from'];
    final senderId = rawSender is int
        ? rawSender
        : int.tryParse(rawSender?.toString() ?? '');
    if (senderId != _otherUserId) return;

    // Accept bool or bool-like values ("true", 1, etc.).
    final rawTyping = event['is_typing'] ?? event['typing'];
    final isTyping = rawTyping is bool
        ? rawTyping
        : rawTyping?.toString().toLowerCase() == 'true' || rawTyping == 1;
    if (!mounted) return;

    final wasNearBottom = _isNearBottom();
    _typingClearTimer?.cancel();
    setState(() => _isTyping = isTyping);
    if (isTyping) {
      if (wasNearBottom) _scrollToBottom();
      // README §3.4: auto-hide after ~5s without a fresh `true`.
      _typingClearTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => _isTyping = false);
      });
    }
  }

  bool _isNearBottom() {
    if (!_scrollCtrl.hasClients) return true;
    final max = _scrollCtrl.position.maxScrollExtent;
    final current = _scrollCtrl.position.pixels;
    return (max - current) < 120;
  }

  void _handleMessageEdited(Map<String, dynamic> event) {
    final msgData = event['message'] as Map<String, dynamic>?;
    if (msgData == null || !mounted) return;
    final updated = ChatMessageModel.fromJson(msgData);
    setState(() {
      final idx = _messages.indexWhere((m) => m.id == updated.id);
      if (idx != -1) _messages[idx] = updated;
    });
  }

  void _handleMessagesDeleted(Map<String, dynamic> event) {
    final ids = (event['message_ids'] as List<dynamic>?)
            ?.map((e) => e as int)
            .toSet() ??
        <int>{};
    if (ids.isEmpty || !mounted) return;
    setState(() {
      _messages.removeWhere((m) => ids.contains(m.id));
      _pinnedMessages.removeWhere((m) => ids.contains(m.id));
    });
  }

  void _handlePinUpdated(Map<String, dynamic> event) {
    final msgData = event['message'] as Map<String, dynamic>?;
    if (msgData == null || !mounted) return;
    final updated = ChatMessageModel.fromJson(msgData);
    setState(() {
      final idx = _messages.indexWhere((m) => m.id == updated.id);
      if (idx != -1) _messages[idx] = updated;
      _pinnedMessages = _messages
          .where((m) => m.pinnedAt != null)
          .toList()
        ..sort((a, b) => b.pinnedAt!.compareTo(a.pinnedAt!));
    });
  }

  void _handleMessagesSeen(Map<String, dynamic> event) {
    final byUserId = event['by_user_id'] as int?;
    if (byUserId != _otherUserId || !mounted) return;
    final myId = ref.read(authProvider).whenOrNull(data: (u) => u?.id);
    setState(() {
      for (var i = 0; i < _messages.length; i++) {
        if (_messages[i].senderId == myId && !_messages[i].isRead) {
          _messages[i] = _messages[i].copyWith(isRead: true);
        }
      }
    });
  }

  void _handleChatError(Map<String, dynamic> event) {
    if (!mounted) return;
    final error = event['error'] as String? ?? 'An error occurred.';
    final code = event['code'] as String?;
    if (code == 'USER_BLOCKED' || code == 'MESSAGING_UNAVAILABLE') {
      setState(() {
        _lockMessage = error;
        _lockCanUnblock = code == 'USER_BLOCKED';
        _messages.removeWhere((m) => m.isPending);
      });
      return;
    }
    if (code == 'ACCOUNT_RESTRICTED') {
      context.showErrorSnackBar(error);
      ref.read(authProvider.notifier).logout();
      return;
    }
    if (code == 'FEATURE_DISABLED') {
      setState(() {
        _canSend = false;
        // The rejected send never gets a server echo — drop its bubble.
        _messages.removeWhere((m) => m.isPending);
      });
    }
    // Quota may have changed (limit hit, plan expired) — re-sync the gate.
    ref.read(subscriptionProvider.notifier).refresh();
    context.showErrorSnackBar(error);
  }

  // ── Block / report (App Store guideline 1.2) ───────────────────────────

  Future<void> _blockUser() async {
    final name = widget.conversation.userFullName;
    final ok = await confirmDestructive(
      context,
      title: 'Block $name?',
      message: "You won't see this chat or get messages from $name, and you "
          "can't message them. They are not told. You can unblock them in "
          'Settings > Blocked users.',
      action: 'Block',
    );
    if (!ok || !mounted) return;
    final err =
        await ref.read(blockedUsersProvider.notifier).block(_otherUserId);
    if (!mounted) return;
    if (err != null) {
      context.showErrorSnackBar(err);
      return;
    }
    context.showSuccessSnackBar('$name is blocked.');
    Navigator.of(context).pop();
  }

  Future<void> _unblockUser() async {
    final err =
        await ref.read(blockedUsersProvider.notifier).unblock(_otherUserId);
    if (!mounted) return;
    if (err != null) {
      context.showErrorSnackBar(err);
      return;
    }
    setState(() {
      _lockMessage = null;
      _lockCanUnblock = false;
    });
    context.showSuccessSnackBar('Unblocked.');
  }

  /// Report the person, or one message they sent ([messageId]).
  Future<void> _reportUser({int? messageId}) async {
    final sent = await ReportSheet.show(
      context,
      title: messageId == null ? 'Report user' : 'Report message',
      onSubmit: (reason, description) async {
        final result = await MessagingRepository(dio: ref.read(dioProvider))
            .reportUser(
          userId: _otherUserId,
          messageId: messageId,
          reason: reason,
          description: description,
        );
        return result.fold((f) => f.message, (_) => null);
      },
    );
    if (sent && mounted) {
      context.showSuccessSnackBar(
          'Report sent. Our team will review it shortly.');
    }
  }

  // ── Send text ──────────────────────────────────────────────────────────

  /// Server lock (chat_error) or plan gate (feature_usage.direct_message).
  bool get _sendAllowed =>
      _canSend &&
      _lockMessage == null &&
      planAccess(ref.read(subscriptionProvider).asData?.value,
              PlanFeature.directMessage)
          .allowed;

  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || !_sendAllowed) return;
    final myId =
        ref.read(authProvider).whenOrNull(data: (u) => u?.id) ?? 0;
    final ws = ref.read(wsServiceProvider);

    if (_editingMessage != null) {
      ws.send({
        'type': 'edit_message',
        'message_id': _editingMessage!.id,
        'content': text,
      });
      setState(() => _editingMessage = null);
      _textCtrl.clear();
      return;
    }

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
      replyTo: _replyingTo != null
          ? ReplyToModel(
              id: _replyingTo!.id,
              senderId: _replyingTo!.senderId,
              content: _replyingTo!.content,
              messageType: _replyingTo!.messageType,
              fileName: _replyingTo!.fileName,
            )
          : null,
    );
    setState(() {
      _messages.add(optimistic);
      _replyingTo = null;
    });
    _textCtrl.clear();

    final payload = <String, dynamic>{
      'type': 'chat_message',
      'recipient_id': _otherUserId,
      'content': text,
      'message_type': 'text',
    };
    if (optimistic.replyTo != null) {
      payload['reply_to_id'] = optimistic.replyTo!.id;
    }
    ws.send(payload);
    _scrollToBottom();
  }

  // ── Send file ──────────────────────────────────────────────────────────

  Future<void> _pickAndSendFile() async {
    if (!_sendAllowed) return;
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null || !mounted) return;

    final mimeType = _mimeFromExtension(file.extension ?? '');
    final base64Data = 'data:$mimeType;base64,${base64Encode(bytes)}';
    final myId =
        ref.read(authProvider).whenOrNull(data: (u) => u?.id) ?? 0;

    final optimistic = ChatMessageModel(
      id: DateTime.now().millisecondsSinceEpoch,
      senderId: myId,
      senderEmail: '',
      recipientId: _otherUserId,
      content: '',
      messageType: 'file',
      fileName: file.name,
      fileSize: bytes.length,
      fileType: mimeType,
      timestamp: DateTime.now(),
      isRead: false,
      isPending: true,
    );

    setState(() {
      _messages.add(optimistic);
      _isSendingFile = true;
    });
    _scrollToBottom();

    ref.read(wsServiceProvider).send({
      'type': 'chat_message',
      'recipient_id': _otherUserId,
      'content': '',
      'message_type': 'file',
      'file_data': base64Data,
      'file_name': file.name,
      'file_type': mimeType,
    });

    setState(() => _isSendingFile = false);
  }

  String _mimeFromExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'txt':
        return 'text/plain';
      case 'mp4':
        return 'video/mp4';
      case 'mp3':
        return 'audio/mpeg';
      default:
        return 'application/octet-stream';
    }
  }

  // ── Typing ─────────────────────────────────────────────────────────────

  void _onTypingChanged(bool isTyping) {
    ref.read(wsServiceProvider).send({
      'type': 'typing',
      'recipient_id': _otherUserId,
      'is_typing': isTyping,
    });
  }

  // ── Context menu ───────────────────────────────────────────────────────

  void _showContextMenu(ChatMessageModel msg) {
    final myId =
        ref.read(authProvider).whenOrNull(data: (u) => u?.id) ?? 0;
    final isMine = msg.senderId == myId;
    final isPinned = msg.pinnedAt != null;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.s8),
            const AppSheetHandle(),
            const SizedBox(height: AppSpacing.s8),
            if (msg.messageType == 'text' && msg.content.isNotEmpty)
              _ContextOption(
                icon: Icons.content_copy_rounded,
                label: 'Copy',
                onTap: () {
                  Navigator.pop(context);
                  _copyMessage(msg);
                },
              ),
            _ContextOption(
              icon: Icons.reply_rounded,
              label: 'Reply',
              onTap: () {
                Navigator.pop(context);
                setState(() => _replyingTo = msg);
              },
            ),
            if (isMine && msg.messageType == 'text' && !msg.isPending)
              _ContextOption(
                icon: Icons.edit_rounded,
                label: 'Edit',
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _editingMessage = msg;
                    _replyingTo = null;
                  });
                  _textCtrl.text = msg.content;
                  _textCtrl.selection = TextSelection.fromPosition(
                      TextPosition(offset: _textCtrl.text.length));
                },
              ),
            _ContextOption(
              icon: isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
              label: isPinned ? 'Unpin' : 'Pin',
              onTap: () {
                Navigator.pop(context);
                ref.read(wsServiceProvider).send({
                  'type': 'pin_message',
                  'message_id': msg.id,
                  'pinned': !isPinned,
                });
              },
            ),
            _ContextOption(
              icon: Icons.delete_outline_rounded,
              label: 'Delete for me',
              isDestructive: true,
              onTap: () async {
                Navigator.pop(context);
                final ok = await confirmDestructive(
                  context,
                  title: 'Delete message?',
                  message: 'It will be removed from your side of the chat.',
                  action: 'Delete',
                );
                if (!ok || !mounted) return;
                ref.read(wsServiceProvider).send({
                  'type': 'delete_messages',
                  'message_ids': [msg.id],
                  'scope': 'me',
                });
              },
            ),
            if (!isMine && !msg.isPending)
              _ContextOption(
                icon: Icons.flag_outlined,
                label: 'Report message',
                isDestructive: true,
                onTap: () {
                  Navigator.pop(context);
                  _reportUser(messageId: msg.id);
                },
              ),
            if (isMine)
              _ContextOption(
                icon: Icons.delete_forever_rounded,
                label: 'Delete for everyone',
                isDestructive: true,
                onTap: () async {
                  Navigator.pop(context);
                  final ok = await confirmDestructive(
                    context,
                    title: 'Delete for everyone?',
                    message: 'The message will be removed for both of you. '
                        'This cannot be undone.',
                    action: 'Delete',
                  );
                  if (!ok || !mounted) return;
                  ref.read(wsServiceProvider).send({
                    'type': 'delete_messages',
                    'message_ids': [msg.id],
                    'scope': 'everyone',
                  });
                },
              ),
            const SizedBox(height: AppSpacing.s8),
          ],
        ),
      ),
    );
  }

  void _copyMessage(ChatMessageModel msg) {
    Clipboard.setData(ClipboardData(text: msg.content));
    context.showCopiedSnackBar('Message copied');
  }

  void _sendTypingStopped() {
    _ws.send({
      'type': 'typing',
      'recipient_id': _otherUserId,
      'is_typing': false,
    });
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final max = _scrollCtrl.position.maxScrollExtent;
      if (animated) {
        _scrollCtrl.animateTo(max,
            duration: AppMotion.slow, curve: AppMotion.enter);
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
    final access = planAccess(ref.watch(subscriptionProvider).asData?.value,
        PlanFeature.directMessage);
    final canSend = _canSend && access.allowed && _lockMessage == null;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _ChatAppBar(
        conversation: widget.conversation,
        isConnected: isConnected,
        isTyping: _isTyping,
        onReport: _reportUser,
        onBlock: _blockUser,
      ),
      body: Column(
        children: [
          if (_pinnedMessages.isNotEmpty)
            _PinnedBanner(
              latest: _pinnedMessages.first,
              all: _pinnedMessages,
            ),
          Expanded(
            child: _isLoading
                ? const _ThreadSkeleton()
                : _error != null
                    ? AppErrorState(
                        message: _error!,
                        onRetry: () {
                          setState(() {
                            _isLoading = true;
                            _error = null;
                          });
                          _loadHistory();
                        },
                      )
                    : _MessageList(
                        messages: _messages,
                        myId: myId,
                        isTyping: _isTyping,
                        scrollController: _scrollCtrl,
                        onLongPress: _showContextMenu,
                      ),
          ),
          if (_lockMessage != null)
            _BlockedBanner(
              message: _lockMessage!,
              onUnblock: _lockCanUnblock ? _unblockUser : null,
            )
          else if (!canSend)
            LockedFeatureBanner(
              title: access.allowed ? 'Messaging unavailable' : access.title,
              message: switch (access.reason) {
                PlanAccessReason.noSubscription =>
                  'You need an active subscription to send messages.',
                PlanAccessReason.limitReached =>
                  "You've used all messages for this billing cycle. "
                      'You can still read your chats.',
                _ => 'Direct messaging is not included in your current plan.',
              },
            ),
          if (_editingMessage != null)
            _EditBar(
              message: _editingMessage!,
              onCancel: () => setState(() {
                _editingMessage = null;
                _textCtrl.clear();
              }),
            ),
          if (_replyingTo != null && _editingMessage == null)
            _ReplyBar(
              message: _replyingTo!,
              onCancel: () => setState(() => _replyingTo = null),
            ),
          _InputBar(
            controller: _textCtrl,
            onSend: _send,
            onAttach: _pickAndSendFile,
            onTypingChanged: _onTypingChanged,
            canSend: canSend,
            isSendingFile: _isSendingFile,
          ),
        ],
      ),
    );
  }
}

// Helper extension on ChatMessageModel
extension _ChatMessageExt on ChatMessageModel {
  bool get isFile => messageType == 'file';
  bool get isImage {
    final t = fileType ?? '';
    return isFile && t.startsWith('image/');
  }
}

// ── App bar ───────────────────────────────────────────────────────────────────

class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final ConversationModel conversation;
  final bool isConnected;
  final bool isTyping;
  final VoidCallback onReport;
  final VoidCallback onBlock;
  const _ChatAppBar({
    required this.conversation,
    required this.isConnected,
    required this.isTyping,
    required this.onReport,
    required this.onBlock,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.title),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.title),
            onSelected: (v) => v == 'report' ? onReport() : onBlock(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'report', child: Text('Report user')),
              PopupMenuItem(value: 'block', child: Text('Block user')),
            ],
          ),
        ],
        title: Row(
          children: [
            ChatAvatar(initials: conversation.initials, size: 36),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    conversation.userFullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.subtitle,
                  ),
                  if (isTyping)
                    const _TypingSubtitle()
                  else
                    Text(
                      isConnected ? 'Online' : 'Connecting…',
                      style: AppText.caption.copyWith(
                        height: 1.2,
                        color: isConnected
                            ? AppColors.successText
                            : AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _TypingSubtitle extends StatefulWidget {
  const _TypingSubtitle();

  @override
  State<_TypingSubtitle> createState() => _TypingSubtitleState();
}

class _TypingSubtitleState extends State<_TypingSubtitle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _fade = Tween<double>(begin: 0.45, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: Text(
          'typing…',
          style: AppText.caption.copyWith(
            height: 1.2,
            color: AppColors.brand700,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

/// Person avatar for chat (inbox rows, thread bar): `sunken` circle with
/// the initials in `brand950`.
class ChatAvatar extends StatelessWidget {
  final String initials;
  final double size;
  const ChatAvatar({super.key, required this.initials, this.size = 48});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.sunken,
          shape: BoxShape.circle,
        ),
        child: Text(
          initials,
          style: (size >= 44 ? AppText.subtitle : AppText.label).copyWith(
            color: AppColors.brand950,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

// ── Blocked banner ────────────────────────────────────────────────────────────

class _BlockedBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onUnblock;
  const _BlockedBanner({required this.message, this.onUnblock});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message,
                  style: AppText.label.copyWith(color: AppColors.body)),
              if (onUnblock != null) ...[
                const SizedBox(height: AppSpacing.s8),
                OutlinedButton(onPressed: onUnblock, child: const Text('Unblock')),
              ],
            ],
          ),
        ),
      );
}

// ── Pinned banner ─────────────────────────────────────────────────────────────

class _PinnedBanner extends StatelessWidget {
  final ChatMessageModel latest;
  final List<ChatMessageModel> all;
  const _PinnedBanner({required this.latest, required this.all});

  @override
  Widget build(BuildContext context) {
    final preview = latest.isFile
        ? 'File: ${latest.fileName ?? ''}'
        : latest.content;
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: () => _showPinnedSheet(context),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              const Icon(Icons.push_pin_rounded,
                  size: 16, color: AppColors.brand600),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(color: AppColors.title),
                ),
              ),
              if (all.length > 1) ...[
                const SizedBox(width: AppSpacing.s8),
                Text('${all.length} pinned', style: AppText.caption),
              ],
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  void _showPinnedSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: AppSpacing.s12),
            const AppSheetHandle(),
            const SizedBox(height: AppSpacing.s12),
            Text('Pinned messages', style: AppText.title),
            const SizedBox(height: AppSpacing.s8),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                itemCount: all.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, indent: AppSpacing.s16),
                itemBuilder: (_, i) {
                  final m = all[i];
                  final text =
                      m.isFile ? 'File: ${m.fileName ?? ''}' : m.content;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                    child: Text(text,
                        style: AppText.body.copyWith(color: AppColors.title)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Context menu option ───────────────────────────────────────────────────────

class _ContextOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  const _ContextOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 48,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      leading: Icon(icon,
          size: 22,
          color: isDestructive ? AppColors.errorText : AppColors.muted),
      title: Text(
        label,
        style: AppText.body.copyWith(
          color: isDestructive ? AppColors.errorText : AppColors.title,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

// ── Reply / edit bar (above the composer) ────────────────────────────────────

/// What the next send will do: reply to a message or replace its text.
class _ComposerContextBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final String preview;
  final VoidCallback onCancel;
  const _ComposerContextBar({
    required this.icon,
    required this.label,
    required this.preview,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s8, AppSpacing.s4, AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          AppIconTile(icon, size: 36),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppText.caption.copyWith(
                    color: AppColors.brand700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: AppColors.body,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close_rounded,
                size: 20, color: AppColors.muted),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

class _ReplyBar extends StatelessWidget {
  final ChatMessageModel message;
  final VoidCallback onCancel;
  const _ReplyBar({required this.message, required this.onCancel});

  @override
  Widget build(BuildContext context) => _ComposerContextBar(
        icon: Icons.reply_rounded,
        label: 'Replying to',
        preview: message.isFile
            ? 'File: ${message.fileName ?? ''}'
            : message.content,
        onCancel: onCancel,
      );
}

class _EditBar extends StatelessWidget {
  final ChatMessageModel message;
  final VoidCallback onCancel;
  const _EditBar({required this.message, required this.onCancel});

  @override
  Widget build(BuildContext context) => _ComposerContextBar(
        icon: Icons.edit_rounded,
        label: 'Edit message',
        preview: message.content,
        onCancel: onCancel,
      );
}

// ── Message list ──────────────────────────────────────────────────────────────

class _MessageList extends StatelessWidget {
  final List<ChatMessageModel> messages;
  final int myId;
  final bool isTyping;
  final ScrollController scrollController;
  final void Function(ChatMessageModel) onLongPress;

  const _MessageList({
    required this.messages,
    required this.myId,
    required this.isTyping,
    required this.scrollController,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty && !isTyping) {
      return const AppEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No messages yet',
        message: 'Send a message to start the conversation.',
      );
    }
    final itemCount = messages.length + (isTyping ? 1 : 0);
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s8),
      itemCount: itemCount,
      itemBuilder: (_, i) {
        if (isTyping && i == messages.length) {
          return const _TypingBubble();
        }
        final msg = messages[i];
        final isMine = msg.senderId == myId;
        final showDate = i == 0 ||
            !_sameDay(messages[i - 1].timestamp, msg.timestamp);
        return Column(
          children: [
            if (showDate) _DateSeparator(date: msg.timestamp),
            GestureDetector(
              onLongPress: () => onLongPress(msg),
              child: _Bubble(message: msg, isMine: isMine),
            ),
          ],
        );
      },
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ── Typing bubble ─────────────────────────────────────────────────────────────

/// Corner radii of a bubble: 16 everywhere except the tail corner (4).
BorderRadius _bubbleRadius(bool isMine) => BorderRadius.only(
      topLeft: const Radius.circular(AppRadius.lg),
      topRight: const Radius.circular(AppRadius.lg),
      bottomLeft: Radius.circular(isMine ? AppRadius.lg : 4),
      bottomRight: Radius.circular(isMine ? 4 : AppRadius.lg),
    );

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 6, top: AppSpacing.s4),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: _bubbleRadius(false),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TypingDot(controller: _ctrl, delay: 0.0),
              const SizedBox(width: AppSpacing.s4),
              _TypingDot(controller: _ctrl, delay: 0.15),
              const SizedBox(width: AppSpacing.s4),
              _TypingDot(controller: _ctrl, delay: 0.30),
            ],
          ),
        ),
      );
}

class _TypingDot extends StatelessWidget {
  final AnimationController controller;
  final double delay;
  const _TypingDot({required this.controller, required this.delay});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          // Triangle wave 0→1→0 offset by [delay].
          final phase = (controller.value - delay) % 1.0;
          final t = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
          return Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.muted.withValues(alpha: 0.3 + 0.7 * t),
              shape: BoxShape.circle,
            ),
          );
        },
      );
}

/// Day label between messages: a small `sunken` pill.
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
            : DateFormat('d MMM y').format(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: 2),
          decoration: const BoxDecoration(
            color: AppColors.sunken,
            borderRadius: AppRadius.fullAll,
          ),
          child: Text(
            label,
            style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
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
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          color: isMine ? AppColors.brand950 : AppColors.surface,
          border: isMine ? null : Border.all(color: AppColors.border),
          borderRadius: _bubbleRadius(isMine),
        ),
        child: message.isImage
            ? _ImageBubble(message: message, isMine: isMine)
            : message.isFile
                ? _FileBubble(message: message, isMine: isMine)
                : _TextBubble(message: message, isMine: isMine),
      ),
    );
  }
}

// ── Text bubble ───────────────────────────────────────────────────────────────

class _TextBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;
  const _TextBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s12, AppSpacing.s8, AppSpacing.s12, 6),
        // Bubble is as wide as its widest line (quote, text or time); the
        // text starts on the left, the time sits bottom-right.
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message.replyTo != null)
                _QuotedBlock(replyTo: message.replyTo!, isMine: isMine),
              Text(
                message.content,
                style: AppText.body.copyWith(
                  color: isMine ? AppColors.surface : AppColors.title,
                ),
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerRight,
                child: _Timestamp(message: message, isMine: isMine),
              ),
            ],
          ),
        ),
      );
}

// ── Image bubble ──────────────────────────────────────────────────────────────

class _ImageBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;
  const _ImageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final url = message.fileUrl;
    return ClipRRect(
      borderRadius: _bubbleRadius(isMine),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (url != null)
            GestureDetector(
              onTap: () => _openUrl(url),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => _FileBubble(
                  message: message,
                  isMine: isMine,
                ),
              ),
            )
          else
            _FileBubble(message: message, isMine: isMine),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s12, AppSpacing.s4, AppSpacing.s12, 6),
            child: _Timestamp(message: message, isMine: isMine),
          ),
        ],
      ),
    );
  }

  void _openUrl(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

// ── File bubble ───────────────────────────────────────────────────────────────

class _FileBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;
  const _FileBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final textColor = isMine ? AppColors.surface : AppColors.title;
    final subColor =
        isMine ? AppColors.surface.withValues(alpha: 0.7) : AppColors.muted;
    final iconColor = isMine ? AppColors.mint200 : AppColors.brand950;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s8, AppSpacing.s8, AppSpacing.s8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIconTile(
                _fileIcon(message.fileType ?? ''),
                size: 44,
                color: iconColor,
                background: isMine
                    ? AppColors.surface.withValues(alpha: 0.12)
                    : AppColors.sunken,
              ),
              const SizedBox(width: AppSpacing.s12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.fileName ?? 'File',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (message.fileSize != null)
                      Text(
                        _formatSize(message.fileSize!),
                        style: AppText.caption.copyWith(color: subColor),
                      ),
                  ],
                ),
              ),
              if (message.fileUrl != null && !message.isPending)
                IconButton(
                  tooltip: 'Download',
                  onPressed: () => launchUrl(
                    Uri.parse(message.fileUrl!),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: Icon(Icons.download_rounded, color: iconColor, size: 22),
                )
              else
                const SizedBox(width: AppSpacing.s8),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s4),
            child: _Timestamp(message: message, isMine: isMine),
          ),
        ],
      ),
    );
  }

  IconData _fileIcon(String mime) {
    if (mime.startsWith('image/')) return Icons.image_outlined;
    if (mime == 'application/pdf') return Icons.picture_as_pdf_outlined;
    if (mime.contains('word') || mime.contains('document')) {
      return Icons.description_outlined;
    }
    if (mime.contains('sheet') || mime.contains('excel')) {
      return Icons.table_chart_outlined;
    }
    if (mime.startsWith('video/')) return Icons.video_file_outlined;
    if (mime.startsWith('audio/')) return Icons.audio_file_outlined;
    return Icons.insert_drive_file_outlined;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

// ── Shared bubble pieces ──────────────────────────────────────────────────────

/// The message being replied to, inside the reply bubble (tinted block,
/// no coloured stripe).
class _QuotedBlock extends StatelessWidget {
  final ReplyToModel replyTo;
  final bool isMine;
  const _QuotedBlock({required this.replyTo, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final preview = replyTo.messageType == 'file'
        ? 'File: ${replyTo.fileName ?? ''}'
        : replyTo.content;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8, vertical: 6),
      decoration: BoxDecoration(
        color: isMine
            ? AppColors.surface.withValues(alpha: 0.12)
            : AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.reply_rounded,
              size: 14,
              color: isMine ? AppColors.mint200 : AppColors.brand700,
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
          Flexible(
            child: Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: isMine
                    ? AppColors.surface.withValues(alpha: 0.8)
                    : AppColors.body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Timestamp extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;
  const _Timestamp({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final meta = AppText.caption.copyWith(
      height: 1.3,
      color: isMine ? AppColors.surface.withValues(alpha: 0.7) : AppColors.muted,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.isEdited)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s4),
            child: Text('edited', style: meta),
          ),
        Text(
          DateFormat('h:mm a').format(message.timestamp.toLocal()),
          style: meta,
        ),
        if (isMine) ...[
          const SizedBox(width: AppSpacing.s4),
          Icon(
            message.isPending
                ? Icons.access_time_rounded
                : message.isRead
                    ? Icons.done_all_rounded
                    : Icons.done_rounded,
            size: 14,
            semanticLabel: message.isPending
                ? 'Sending'
                : message.isRead
                    ? 'Seen'
                    : 'Sent',
            color: message.isRead && !message.isPending
                ? AppColors.mint200
                : AppColors.surface.withValues(alpha: 0.7),
          ),
        ],
      ],
    );
  }
}

/// Bubble-shaped placeholders while the history loads.
class _ThreadSkeleton extends StatelessWidget {
  const _ThreadSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bubble(double w, double h, bool mine) => Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            child: SkeletonBox(width: w, height: h, radius: _bubbleRadius(mine)),
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        bubble(200, 44, false),
        bubble(150, 44, true),
        bubble(240, 64, false),
        bubble(120, 44, true),
        bubble(220, 44, true),
        bubble(180, 44, false),
      ],
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final void Function(bool) onTypingChanged;
  final bool canSend;
  final bool isSendingFile;

  const _InputBar({
    required this.controller,
    required this.onSend,
    required this.onAttach,
    required this.onTypingChanged,
    required this.canSend,
    required this.isSendingFile,
  });

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  // README §3.4 cadence:
  //   - fire `true` on first keystroke
  //   - refresh `true` every ~3s while typing continues
  //   - fire `false` when input is cleared or the user goes idle (~2s)
  Timer? _idleTimer;
  Timer? _refreshTimer;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    // Catches programmatic clears (e.g. after sending a message).
    if (widget.controller.text.isEmpty && _isTyping) _stopTyping();
  }

  void _onTextChanged(String value) {
    if (value.isEmpty) {
      _stopTyping();
      return;
    }
    if (!_isTyping) {
      _isTyping = true;
      widget.onTypingChanged(true);
      _refreshTimer?.cancel();
      _refreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (_isTyping) widget.onTypingChanged(true);
      });
    }
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 2), _stopTyping);
  }

  void _stopTyping() {
    _idleTimer?.cancel();
    _refreshTimer?.cancel();
    if (!_isTyping) return;
    _isTyping = false;
    widget.onTypingChanged(false);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _idleTimer?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canInteract = widget.canSend && !widget.isSendingFile;
    const fieldBorder = OutlineInputBorder(
      borderRadius: AppRadius.lgAll,
      borderSide: BorderSide.none,
    );
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4, AppSpacing.s8, AppSpacing.s12, AppSpacing.s8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Attachment button
              IconButton(
                tooltip: 'Attach a file',
                onPressed: canInteract ? widget.onAttach : null,
                icon: widget.isSendingFile
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.brand600),
                      )
                    : Icon(
                        Icons.attach_file_rounded,
                        color: canInteract ? AppColors.muted : AppColors.subtle,
                        size: 22,
                      ),
              ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  enabled: canInteract,
                  maxLines: 4,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: _onTextChanged,
                  style: AppText.body.copyWith(color: AppColors.title),
                  decoration: InputDecoration(
                    hintText: 'Message…',
                    hintStyle: AppText.body.copyWith(color: AppColors.subtle),
                    filled: true,
                    fillColor: AppColors.sunken,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                    border: fieldBorder,
                    enabledBorder: fieldBorder,
                    disabledBorder: fieldBorder,
                    focusedBorder: fieldBorder,
                  ),
                  onSubmitted: (_) => widget.onSend(),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Tooltip(
                message: 'Send',
                child: Material(
                  color: canInteract ? AppColors.brand950 : AppColors.sunken,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: canInteract ? widget.onSend : null,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.send_rounded,
                        size: 20,
                        color: canInteract
                            ? AppColors.surface
                            : AppColors.subtle,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
