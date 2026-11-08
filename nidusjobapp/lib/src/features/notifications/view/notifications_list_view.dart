import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_model.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all notifications'),
        content:
            const Text('This will permanently delete all your notifications.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete all',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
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
      backgroundColor: Colors.white,
      appBar: AppHeader(
        title: 'Notifications',
        showBell: false,
        actions: [
          if (state.unread > 0)
            TextButton(
              onPressed: () =>
                  ref.read(notificationListProvider.notifier).markAllRead(),
              child: const Text('Mark all read',
                  style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          if (state.items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Delete all',
              onPressed: () => _confirmDeleteAll(context),
            ),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(NotificationListState state) {
    if (state.isLoading) return _LoadingSkeleton();
    if (state.error != null && state.items.isEmpty) {
      return _ErrorState(
        message: state.error!,
        onRetry: () => ref.read(notificationListProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) return const _EmptyState();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.read(notificationListProvider.notifier).refresh(),
      child: ListView.separated(
        controller: _scrollCtrl,
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: AppColors.grey100),
        itemBuilder: (_, i) {
          if (i == state.items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2)),
            );
          }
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

// ── Notification tile ─────────────────────────────────────────────────────────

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
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.error,
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.white, size: 22),
      ),
      onDismissed: (_) => onDelete(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: unread
              ? AppColors.primary.withValues(alpha: 0.05)
              : Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NotifIcon(type: notification.notificationType),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.notificationTypeDisplay,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: unread
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: AppColors.black87,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.data.message,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _timeAgo(notification.createdAt),
                      style: const TextStyle(
                          color: AppColors.grey500, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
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
    return DateFormat('MMM d').format(dt);
  }
}

class _NotifIcon extends StatelessWidget {
  final String type;
  const _NotifIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    switch (type) {
      case 'new_job_match':
      case 'job_alert':
        icon = Icons.work_outline_rounded;
        color = AppColors.primary;
        break;
      case 'application_status_update':
      case 'application_accepted':
        icon = Icons.check_circle_outline_rounded;
        color = AppColors.success;
        break;
      case 'interview_scheduled':
      case 'interview_scheduled_notification':
        icon = Icons.calendar_today_outlined;
        color = AppColors.boostedGold1;
        break;
      case 'discount_coupon':
      case 'plan_expiry':
        icon = Icons.local_offer_outlined;
        color = AppColors.error;
        break;
      default:
        icon = Icons.notifications_none_rounded;
        color = AppColors.textMuted;
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

// ── States ────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none_rounded,
                size: 56, color: AppColors.grey300),
            const SizedBox(height: 16),
            const Text('No notifications',
                style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
}

class _LoadingSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView.builder(
        itemCount: 8,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ShimmerBox(width: 40, height: 40, radius: 20),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ShimmerBox(width: 140, height: 13),
                    SizedBox(height: 8),
                    _ShimmerBox(width: 260, height: 12),
                    SizedBox(height: 6),
                    _ShimmerBox(width: 80, height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  const _ShimmerBox(
      {required this.width, required this.height, this.radius = 6});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.grey200,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}
