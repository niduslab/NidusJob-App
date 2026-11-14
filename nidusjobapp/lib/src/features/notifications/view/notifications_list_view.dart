import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_model.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class NotificationsListView extends ConsumerStatefulWidget {
  static const routePath = '/notifications';
  const NotificationsListView({super.key});

  @override
  ConsumerState<NotificationsListView> createState() =>
      _NotificationsListViewState();
}

class _NotificationsListViewState
    extends ConsumerState<NotificationsListView> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationListProvider.notifier).refresh();
    });
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(notificationListProvider.notifier).loadMore();
    }
  }

  void _handleTap(NotificationModel notif) async {
    if (!notif.isRead) {
      ref.read(notificationListProvider.notifier).markRead(notif.id);
    }
    _navigate(context, notif.notificationType, notif.data);
  }

  static void _navigate(
      BuildContext context, String type, NotificationData data) {
    switch (type) {
      case 'support_ticket_replied':
      case 'support_ticket_status_changed':
      case 'support_ticket_reopened':
      case 'support_ticket_created':
        final ticketId = data.ticketId;
        context.push(ticketId != null
            ? SupportTicketView.pathFor(ticketId)
            : SupportView.routePath);
        break;
      case 'job_interview_invitation_sent':
      case 'job_interview_invitation_rescheduled':
      case 'job_interview_invitation_cancelled':
        final token = data.invitationToken;
        context.push(token != null
            ? InvitationDetailView.pathFor(token)
            : InterviewInvitationsView.routePath);
        break;
      case 'new_job_match':
      case 'job_alert':
        context.push(RecommendedJobsView.routePath);
        break;
      // Nijo: answers needed, credits added, daily brief, activity.
      case 'assistant_answers_needed':
      case 'assistant_credits_added':
      case 'assistant_daily_brief':
      case 'assistant_activity':
        context.push(assistantPathForLink(data.link));
        break;
      case 'application_status_update':
      case 'application_accepted':
      case 'interview_scheduled_notification':
      case 'interview_scheduled':
        context.push(AppliedJobsView.routePath);
        break;
      default:
        break;
    }
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete all notifications?',
      message: 'This permanently deletes all your notifications.',
      action: 'Delete all',
    );
    if (confirmed && mounted) {
      final err =
          await ref.read(notificationListProvider.notifier).deleteAll();
      if (err != null) {
        messenger.showErrorSnackBar(err);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationListProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppHeader(
        title: 'Notifications',
        showBell: false,
        actions: [
          if (state.unread > 0)
            TextButton(
              onPressed: () =>
                  ref.read(notificationListProvider.notifier).markAllRead(),
              child: const Text('Mark all read'),
            ),
          if (state.items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: AppColors.muted),
              tooltip: 'Delete all',
              onPressed: () => _confirmDeleteAll(context),
            ),
          const SizedBox(width: AppSpacing.s4),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(NotificationListState state) {
    if (state.isLoading) return const _LoadingSkeleton();
    if (state.error != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => ref.read(notificationListProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return const AppEmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'No notifications yet',
        message: "We'll tell you about new job matches, application "
            'updates and interview invitations here.',
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () => ref.read(notificationListProvider.notifier).refresh(),
      child: ListView.separated(
        controller: _scrollCtrl,
        padding: EdgeInsets.only(
            bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) =>
            const Divider(height: 1, indent: _kRowIndent),
        itemBuilder: (_, i) {
          if (i == state.items.length) return const _SkeletonRow();
          return _NotificationTile(
            notification: state.items[i],
            onTap: () => _handleTap(state.items[i]),
            onDelete: () => ref
                .read(notificationListProvider.notifier)
                .delete(state.items[i].id),
          );
        },
      ),
    );
  }
}

/// Where row text starts (gutter + 40px icon + gap): dividers start here.
const double _kRowIndent = AppSpacing.s16 + 40 + AppSpacing.s12;

// ── Notification tile ─────────────────────────────────────────────────────────

/// One notification. Unread rows: faint brand-teal wash, `title` text at
/// 600 and a `brand600` dot. Swipe left to delete.
class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _NotificationTile(
      {required this.notification,
      required this.onTap,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return Dismissible(
      key: Key('notif-${notification.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.s24),
        color: AppColors.error,
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.surface, size: 22),
      ),
      onDismissed: (_) => onDelete(),
      child: Material(
        color: unread ? AppColors.heroWash : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
                AppSpacing.s16, AppSpacing.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NotifIcon(
                    type: notification.notificationType, onTint: unread),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.notificationTypeDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.label.copyWith(
                                color: unread ? AppColors.title : AppColors.body,
                                fontWeight:
                                    unread ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Text(_timeAgo(notification.createdAt),
                              style: AppText.caption),
                          if (unread) ...[
                            const SizedBox(width: AppSpacing.s8),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.brand600,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification.data.message,
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: unread ? AppColors.body : AppColors.muted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM').format(dt);
  }
}

/// Type icon: one neutral treatment (`sunken` circle — `surface` on the
/// unread tint — with a `brand950` icon); the icon shape, not a colour,
/// tells the types apart.
class _NotifIcon extends StatelessWidget {
  final String type;
  final bool onTint;
  const _NotifIcon({required this.type, this.onTint = false});

  static IconData _icon(String type) {
    if (type.startsWith('support_ticket')) return Icons.support_agent_rounded;
    if (type.startsWith('assistant_')) return Icons.smart_toy_outlined;
    if (type.startsWith('job_interview_invitation')) return Icons.event_outlined;
    return switch (type) {
      'new_job_match' || 'job_alert' || 'recommended_job' =>
        Icons.work_outline_rounded,
      'application_status_update' ||
      'application_accepted' =>
        Icons.assignment_turned_in_outlined,
      'application_rejected' => Icons.assignment_late_outlined,
      'interview_scheduled' ||
      'interview_scheduled_notification' =>
        Icons.event_outlined,
      'discount_coupon' => Icons.local_offer_outlined,
      'plan_expiry' => Icons.workspace_premium_outlined,
      'profile_viewed' => Icons.visibility_outlined,
      _ => Icons.notifications_none_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: onTint ? AppColors.surface : AppColors.sunken,
        shape: BoxShape.circle,
      ),
      child: Icon(_icon(type), color: AppColors.brand950, size: 20),
    );
  }
}

// ── Loading ───────────────────────────────────────────────────────────────────

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 40, height: 40, radius: AppRadius.fullAll),
            SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 13),
                  SizedBox(height: AppSpacing.s8),
                  SkeletonBox(height: 12),
                  SizedBox(height: AppSpacing.s4),
                  SkeletonBox(width: 180, height: 12),
                ],
              ),
            ),
          ],
        ),
      );
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) => ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 8,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, indent: _kRowIndent),
        itemBuilder: (_, _) => const _SkeletonRow(),
      );
}
