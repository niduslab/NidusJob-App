import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/model/interview_invitation_model.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// "Action Needed" → "Action needed" (design system: sentence case).
String _sentence(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

/// Invitation status → chip tone: waiting on you = warning, confirmed =
/// success, cancelled by the employer = error, replaced = brand, the rest
/// (declined by you, expired) neutral.
AppTone invitationStatusTone(String status) => switch (status) {
      'pending' => AppTone.warning,
      'accepted' => AppTone.success,
      'cancelled' => AppTone.error,
      'rescheduled' => AppTone.brand,
      _ => AppTone.neutral,
    };

class InterviewInvitationsView extends ConsumerStatefulWidget {
  const InterviewInvitationsView({super.key});

  static const routePath = '/interviews';

  @override
  ConsumerState<InterviewInvitationsView> createState() =>
      _InterviewInvitationsViewState();
}

class _InterviewInvitationsViewState
    extends ConsumerState<InterviewInvitationsView> {
  String? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(interviewInvitationsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(interviewInvitationsProvider);
    final all = async.asData?.value ?? const <InvitationRow>[];
    final rows =
        _status == null ? all : all.where((r) => r.status == _status).toList();

    final Widget body;
    if (async.isLoading && all.isEmpty) {
      body = const _InvitationListSkeleton();
    } else if (async.hasError && all.isEmpty) {
      body = AppErrorState(
        message: "We couldn't load your invitations. Check your connection "
            'and try again.',
        onRetry: () =>
            ref.read(interviewInvitationsProvider.notifier).refresh(),
      );
    } else {
      body = RefreshIndicator(
        color: AppColors.brand950,
        onRefresh: () =>
            ref.read(interviewInvitationsProvider.notifier).refresh(),
        child: rows.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 420,
                    child: AppEmptyState(
                      icon: Icons.event_available_outlined,
                      title: all.isEmpty
                          ? 'No interview invitations yet'
                          : 'Nothing here',
                      message: all.isEmpty
                          ? 'When an employer invites you, you can pick a '
                              'time here.'
                          : 'No invitations with this status.',
                    ),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
                    AppSpacing.s16,
                    AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
                itemCount: rows.length,
                itemBuilder: (_, i) => _InvitationCard(
                  row: rows[i],
                  onTap: () => context
                      .push(InvitationDetailView.pathFor(rows[i].token)),
                ),
              ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Interview invitations', showBell: false),
      body: Column(
        children: [
          _Tabs(
            selected: _status,
            counts: {
              for (final t in invitationStatusTabs)
                t.value: t.value == null
                    ? all.length
                    : all.where((r) => r.status == t.value).length,
            },
            onSelected: (s) => setState(() => _status = s),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final String? selected;
  final Map<String?, int> counts;
  final ValueChanged<String?> onSelected;

  const _Tabs({
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      child: Row(
        children: [
          for (final t in invitationStatusTabs)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.s8),
              child: FilterPill(
                label: _sentence(t.label),
                count: (counts[t.value] ?? 0) > 0 ? counts[t.value] : null,
                selected: t.value == selected,
                onTap: () => onSelected(t.value),
              ),
            ),
        ],
      ),
    );
  }
}

/// Status chip for an invitation ("Action needed", "Confirmed"…).
class InvitationStatusBadge extends StatelessWidget {
  final String status;
  const InvitationStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(
      label: _sentence(invitationStatusLabel(status)),
      tone: invitationStatusTone(status),
      icon: switch (status) {
        'pending' => Icons.schedule_rounded,
        'accepted' => Icons.check_circle_rounded,
        'cancelled' => Icons.cancel_outlined,
        'rescheduled' => Icons.update_rounded,
        _ => null,
      },
    );
  }
}

class _InvitationCard extends StatelessWidget {
  final InvitationRow row;
  final VoidCallback onTap;

  const _InvitationCard({required this.row, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM · h:mm a');
    final (IconData icon, String text, Color color) = switch (row.status) {
      'accepted' when row.acceptedStart != null => (
          Icons.event_available_rounded,
          fmt.format(row.acceptedStart!),
          AppColors.title,
        ),
      'pending' => (
          Icons.schedule_rounded,
          [
            '${row.slotCount} time option${row.slotCount == 1 ? '' : 's'}',
            if (row.expiresAt != null)
              'reply by ${DateFormat('d MMM').format(row.expiresAt!)}',
          ].join(' · '),
          AppColors.warningText,
        ),
      _ => (
          Icons.timer_outlined,
          '${row.durationMinutes} min interview',
          AppColors.muted,
        ),
    };

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JobCompanyLogo(url: row.employer.avatarUrl, name: row.companyLabel),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subtitle,
                ),
                const SizedBox(height: 2),
                Text(
                  [row.jobTitle, row.companyLabel]
                      .where((s) => s.isNotEmpty)
                      .join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label,
                ),
                const SizedBox(height: AppSpacing.s8),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InvitationStatusBadge(status: row.status),
                      ),
                    ),
                    if (row.isPending) ...[
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        'Pick a time',
                        style: AppText.label.copyWith(
                          color: AppColors.brand700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 20, color: AppColors.brand700),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                Row(
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: AppSpacing.s4),
                    Expanded(
                      child: Text(
                        text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton cards while invitations load.
class _InvitationListSkeleton extends StatelessWidget {
  const _InvitationListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      itemCount: 3,
      itemBuilder: (_, _) => const AppCard(
        margin: EdgeInsets.only(bottom: AppSpacing.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 48, height: 48),
            SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 180, height: 14),
                  SizedBox(height: AppSpacing.s8),
                  SkeletonBox(width: 130, height: 12),
                  SizedBox(height: AppSpacing.s8),
                  SkeletonBox(width: 100, height: 20),
                  SizedBox(height: AppSpacing.s12),
                  SkeletonBox(width: 160, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
