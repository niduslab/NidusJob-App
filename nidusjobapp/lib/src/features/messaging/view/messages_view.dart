import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/chat_thread_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Avatar size in the inbox; dividers start after it.
const double _kAvatar = 48;

class MessagesView extends ConsumerStatefulWidget {
  static const routePath = '/messages';
  const MessagesView({super.key});

  @override
  ConsumerState<MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends ConsumerState<MessagesView> {
  final _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(conversationsProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(conversationsProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppHeader(
        title: 'Messages',
        showBell: true,
        onBell: () => context.push(NotificationsListView.routePath),
      ),
      body: Column(
        children: [
          _SearchBar(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
            onClear: () {
              _searchCtrl.clear();
              setState(() => _search = '');
            },
          ),
          Expanded(
            child: state.when(
              loading: () => const _LoadingSkeleton(),
              error: (e, _) => AppErrorState(
                message: e.toString(),
                onRetry: () =>
                    ref.read(conversationsProvider.notifier).refresh(),
              ),
              data: (conversations) {
                final filtered = _search.isEmpty
                    ? conversations
                    : conversations
                        .where((c) => c.userFullName
                            .toLowerCase()
                            .contains(_search.toLowerCase()))
                        .toList();
                if (filtered.isEmpty) {
                  return _search.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'No messages yet',
                          message: 'Employers start conversations. When one '
                              'messages you about a job, it shows up here.',
                        )
                      : AppEmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No conversations match "$_search"',
                          message: 'Try a different name.',
                        );
                }
                return RefreshIndicator(
                  color: AppColors.brand950,
                  onRefresh: () =>
                      ref.read(conversationsProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: EdgeInsets.only(
                        bottom: AppSpacing.s32 +
                            MediaQuery.paddingOf(context).bottom),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      indent: AppSpacing.s16 + _kAvatar + AppSpacing.s12,
                      endIndent: AppSpacing.s16,
                    ),
                    itemBuilder: (_, i) =>
                        _ConversationTile(conversation: filtered[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s4, AppSpacing.s16, AppSpacing.s8),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppText.body.copyWith(color: AppColors.title),
        decoration: InputDecoration(
          hintText: 'Search messages…',
          hintStyle: AppText.body.copyWith(color: AppColors.subtle),
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppColors.muted, size: 20),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, val, _) => val.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close_rounded,
                        size: 18, color: AppColors.muted),
                    onPressed: onClear,
                  ),
          ),
          filled: true,
          fillColor: AppColors.sunken,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: const OutlineInputBorder(
            borderRadius: AppRadius.mdAll,
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: AppRadius.mdAll,
            borderSide: BorderSide.none,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppRadius.mdAll,
            borderSide: BorderSide(color: AppColors.brand600, width: 1.5),
          ),
        ),
      ),
    );
  }
}

// ── Conversation tile ─────────────────────────────────────────────────────────

class _ConversationTile extends StatelessWidget {
  final ConversationModel conversation;
  const _ConversationTile({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final hasUnread = conversation.unreadCount > 0;
    final time = _formatTime(conversation.lastMessageTime);

    return InkWell(
      onTap: () => context.push(
        ChatThreadView.routePath,
        extra: conversation,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
        child: Row(
          children: [
            ChatAvatar(initials: conversation.initials, size: _kAvatar),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.userFullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: hasUnread
                              ? AppText.subtitle
                              : AppText.subtitle.copyWith(
                                  color: AppColors.body,
                                  fontWeight: FontWeight.w500,
                                ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        time,
                        style: hasUnread
                            ? AppText.caption.copyWith(
                                color: AppColors.brand700,
                                fontWeight: FontWeight.w600,
                              )
                            : AppText.caption,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: hasUnread
                              ? AppText.label.copyWith(color: AppColors.title)
                              : AppText.label.copyWith(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w400,
                                ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: AppSpacing.s8),
                        _UnreadBadge(count: conversation.unreadCount),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('d MMM').format(dt);
  }
}

/// Unread count: small `brand950` pill with `surface` text (9+ cap).
class _UnreadBadge extends StatelessWidget {
  final int count;
  const _UnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.brand950,
          borderRadius: AppRadius.fullAll,
        ),
        child: Text(
          count > 9 ? '9+' : '$count',
          style: AppText.micro.copyWith(color: AppColors.surface),
        ),
      );
}

// ── States ────────────────────────────────────────────────────────────────────

/// Skeleton rows shaped like conversation tiles.
class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) => ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 8,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
          child: Row(
            children: [
              SkeletonBox(
                width: _kAvatar,
                height: _kAvatar,
                radius: AppRadius.fullAll,
              ),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 150, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 210, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
