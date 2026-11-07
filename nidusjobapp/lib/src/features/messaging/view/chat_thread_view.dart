import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/chat_message_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/repository/messaging_repository.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/plan_access.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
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

  ChatMessageModel? _replyingTo;
  ChatMessageModel? _editingMessage;

  StreamSubscription<Map<String, dynamic>>? _wsSub;
  Timer? _typingClearTimer;

  int get _otherUserId => widget.conversation.userId;

  @override
  void initState() {
    super.initState();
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
    ref.read(wsServiceProvider).openChat(_otherUserId);
  }

  void _closeChat() {
    if (kDebugMode) debugPrint('[Chat] close_chat → user=$_otherUserId');
    ref.read(wsServiceProvider).closeChat();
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
    _wsSub = ref.read(wsServiceProvider).events.listen((event) {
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
    if (code == 'FEATURE_DISABLED') {
      setState(() {
        _canSend = false;
        // The rejected send never gets a server echo — drop its bubble.
        _messages.removeWhere((m) => m.isPending);
      });
    }
    // Quota may have changed (limit hit, plan expired) — re-sync the gate.
    ref.read(subscriptionProvider.notifier).refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error), backgroundColor: AppColors.error),
    );
  }

  // ── Send text ──────────────────────────────────────────────────────────

  /// Server lock (chat_error) or plan gate (feature_usage.direct_message).
  bool get _sendAllowed =>
      _canSend &&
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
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
              onTap: () {
                Navigator.pop(context);
                ref.read(wsServiceProvider).send({
                  'type': 'delete_messages',
                  'message_ids': [msg.id],
                  'scope': 'me',
                });
              },
            ),
            if (isMine)
              _ContextOption(
                icon: Icons.delete_forever_rounded,
                label: 'Delete for everyone',
                isDestructive: true,
                onTap: () {
                  Navigator.pop(context);
                  ref.read(wsServiceProvider).send({
                    'type': 'delete_messages',
                    'message_ids': [msg.id],
                    'scope': 'everyone',
                  });
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _copyMessage(ChatMessageModel msg) {
    Clipboard.setData(ClipboardData(text: msg.content));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _sendTypingStopped() {
    ref.read(wsServiceProvider).send({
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
    final access = planAccess(ref.watch(subscriptionProvider).asData?.value,
        PlanFeature.directMessage);
    final canSend = _canSend && access.allowed;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _ChatAppBar(
        conversation: widget.conversation,
        isConnected: isConnected,
        isTyping: _isTyping,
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
                        isTyping: _isTyping,
                        scrollController: _scrollCtrl,
                        onLongPress: _showContextMenu,
                      ),
          ),
          if (!canSend)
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
  const _ChatAppBar({
    required this.conversation,
    required this.isConnected,
    required this.isTyping,
  });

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
                  if (isTyping)
                    const _TypingSubtitle()
                  else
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
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: const Text(
          'typing...',
          style: TextStyle(fontSize: 11, color: AppColors.primary),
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
    return InkWell(
      onTap: () => _showPinnedSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: const BoxDecoration(
          color: Color(0xFFF0F4FF),
          border: Border(bottom: BorderSide(color: AppColors.grey200)),
        ),
        child: Row(
          children: [
            const Icon(Icons.push_pin_rounded,
                size: 14, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                preview,
                style: const TextStyle(fontSize: 12, color: AppColors.black87),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 16, color: AppColors.grey500),
          ],
        ),
      ),
    );
  }

  void _showPinnedSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 12),
            const Text('Pinned Messages',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                itemCount: all.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: AppColors.grey100),
                itemBuilder: (_, i) {
                  final m = all[i];
                  final text =
                      m.isFile ? 'File: ${m.fileName ?? ''}' : m.content;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Text(text,
                        style: const TextStyle(
                            fontSize: 14, color: AppColors.black87)),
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
    final color = isDestructive ? AppColors.error : AppColors.black87;
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: TextStyle(fontSize: 15, color: color)),
      onTap: onTap,
      dense: true,
    );
  }
}

// ── Reply bar ─────────────────────────────────────────────────────────────────

class _ReplyBar extends StatelessWidget {
  final ChatMessageModel message;
  final VoidCallback onCancel;
  const _ReplyBar({required this.message, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final preview = message.isFile
        ? 'File: ${message.fileName ?? ''}'
        : message.content;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F4FF),
        border: Border(top: BorderSide(color: AppColors.grey200)),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Reply',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
                Text(
                  preview,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.grey500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                size: 18, color: AppColors.grey500),
            onPressed: onCancel,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

// ── Edit bar ──────────────────────────────────────────────────────────────────

class _EditBar extends StatelessWidget {
  final ChatMessageModel message;
  final VoidCallback onCancel;
  const _EditBar({required this.message, required this.onCancel});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: const BoxDecoration(
          color: Color(0xFFFFF0E0),
          border: Border(top: BorderSide(color: AppColors.grey200)),
        ),
        child: Row(
          children: [
            const Icon(Icons.edit_rounded, size: 16, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Edit message',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  Text(
                    message.content,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.grey500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded,
                  size: 18, color: AppColors.grey500),
              onPressed: onCancel,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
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
      return const Center(
        child: Text('No messages yet. Say hello!',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }
    final itemCount = messages.length + (isTyping ? 1 : 0);
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
          margin: const EdgeInsets.only(bottom: 6, top: 4),
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.grey100,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(16),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TypingDot(controller: _ctrl, delay: 0.0),
              const SizedBox(width: 4),
              _TypingDot(controller: _ctrl, delay: 0.15),
              const SizedBox(width: 4),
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
              color: AppColors.grey500.withValues(alpha: 0.3 + 0.7 * t),
              shape: BoxShape.circle,
            ),
          );
        },
      );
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
        decoration: BoxDecoration(
          color: isMine ? AppColors.primaryDark : AppColors.grey100,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.replyTo != null)
              _QuotedBlock(replyTo: message.replyTo!, isMine: isMine),
            Text(
              message.content,
              style: TextStyle(
                  color: isMine ? Colors.white : AppColors.black87,
                  fontSize: 14),
            ),
            const SizedBox(height: 4),
            _Timestamp(message: message, isMine: isMine),
          ],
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
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(16),
        bottomLeft: Radius.circular(isMine ? 16 : 4),
        bottomRight: Radius.circular(isMine ? 4 : 16),
      ),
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
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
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
    final textColor = isMine ? Colors.white : AppColors.black87;
    final subColor = isMine
        ? Colors.white.withValues(alpha: 0.7)
        : AppColors.grey500;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_fileIcon(message.fileType ?? ''),
                  color: isMine
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.primary,
                  size: 28),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.fileName ?? 'File',
                      style: TextStyle(
                          color: textColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (message.fileSize != null)
                      Text(
                        _formatSize(message.fileSize!),
                        style: TextStyle(color: subColor, fontSize: 11),
                      ),
                  ],
                ),
              ),
              if (message.fileUrl != null && !message.isPending) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => launchUrl(
                    Uri.parse(message.fileUrl!),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Icon(Icons.download_rounded,
                      color: isMine
                          ? Colors.white.withValues(alpha: 0.85)
                          : AppColors.primary,
                      size: 22),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          _Timestamp(message: message, isMine: isMine),
        ],
      ),
    );
  }

  IconData _fileIcon(String mime) {
    if (mime.startsWith('image/')) return Icons.image_rounded;
    if (mime == 'application/pdf') return Icons.picture_as_pdf_rounded;
    if (mime.contains('word') || mime.contains('document')) {
      return Icons.description_rounded;
    }
    if (mime.contains('sheet') || mime.contains('excel')) {
      return Icons.table_chart_rounded;
    }
    if (mime.startsWith('video/')) return Icons.video_file_rounded;
    if (mime.startsWith('audio/')) return Icons.audio_file_rounded;
    return Icons.insert_drive_file_rounded;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

// ── Shared bubble pieces ──────────────────────────────────────────────────────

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
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: isMine
            ? Colors.white.withValues(alpha: 0.15)
            : AppColors.grey200,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: isMine
                ? Colors.white.withValues(alpha: 0.6)
                : AppColors.primary,
            width: 3,
          ),
        ),
      ),
      child: Text(
        preview,
        style: TextStyle(
          fontSize: 11,
          color: isMine
              ? Colors.white.withValues(alpha: 0.8)
              : AppColors.grey500,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _Timestamp extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;
  const _Timestamp({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.isEdited)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                'edited',
                style: TextStyle(
                  fontSize: 9,
                  color: isMine
                      ? Colors.white.withValues(alpha: 0.55)
                      : AppColors.grey400,
                ),
              ),
            ),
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
                  : message.isRead
                      ? Icons.done_all_rounded
                      : Icons.done_rounded,
              size: 12,
              color: message.isPending
                  ? Colors.white54
                  : message.isRead
                      ? AppColors.accent
                      : Colors.white70,
            ),
          ],
        ],
      );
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
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.grey200)),
        ),
        child: Row(
          children: [
            // Attachment button
            IconButton(
              onPressed: canInteract ? widget.onAttach : null,
              icon: widget.isSendingFile
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.primary),
                    )
                  : Icon(
                      Icons.attach_file_rounded,
                      color: canInteract ? AppColors.grey500 : AppColors.grey300,
                      size: 22,
                    ),
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: canInteract ? AppColors.grey100 : AppColors.grey200,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: widget.controller,
                  enabled: canInteract,
                  maxLines: 4,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: _onTextChanged,
                  decoration: const InputDecoration(
                    hintText: 'Message...',
                    hintStyle:
                        TextStyle(color: AppColors.grey500, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                    isDense: true,
                  ),
                  onSubmitted: (_) => widget.onSend(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: canInteract ? widget.onSend : null,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: canInteract ? AppColors.primaryDark : AppColors.grey300,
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
