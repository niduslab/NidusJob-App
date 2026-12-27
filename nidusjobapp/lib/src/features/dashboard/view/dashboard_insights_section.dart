import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_insights_model.dart';
import 'package:nidusjob_mobile/src/features/dashboard/provider/dashboard_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/resume/view/resume_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/features/verification/view/verification_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Home "insights" (port of web dashboard 2026-10-31): application pipeline,
/// weekly activity and next steps. Hidden while loading or on error so the
/// Feed never shows a broken block.
class DashboardInsightsSection extends ConsumerWidget {
  const DashboardInsightsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(dashboardInsightsProvider).asData?.value;
    if (insights == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.s24),
        const Text('Next steps', style: AppText.title),
        const SizedBox(height: AppSpacing.s12),
        _NextStepsCard(insights: insights),
        const SizedBox(height: AppSpacing.s24),
        const Text('Application pipeline', style: AppText.title),
        const SizedBox(height: AppSpacing.s12),
        _PipelineCard(insights: insights),
        const SizedBox(height: AppSpacing.s24),
        const Text('Application activity', style: AppText.title),
        const SizedBox(height: AppSpacing.s12),
        _WeeklyCard(weeks: insights.weekly),
      ],
    );
  }
}

// ── Shared card ──────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => AppCard(child: child);
}

// ── Next steps ───────────────────────────────────────────────────────────────

enum _StepState { done, waiting, todo }

typedef _Step = ({
  _StepState state,
  IconData icon,
  String title,
  String detail,
  VoidCallback? onTap,
});

class _NextStepsCard extends ConsumerWidget {
  final DashboardInsightsModel insights;
  const _NextStepsCard({required this.insights});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).asData?.value;
    final pct = profile?.profileCompleted ?? 0;
    final missing = profile?.completionBreakdown?.sections
            .where((s) => !s.isComplete)
            .map((s) => s.label)
            .toList() ??
        const <String>[];

    final steps = <_Step>[
      _profileStep(context, pct, missing),
      _resumeStep(context),
      _verificationStep(context, pct),
    ];
    final done = steps.where((s) => s.state == _StepState.done).length;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Do these to get noticed by employers',
                  style: AppText.label,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppStatusChip(
                label: '$done/${steps.length} done',
                tone: done == steps.length ? AppTone.success : AppTone.brand,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          for (final s in steps) _StepRow(step: s),
          if (insights.closingSoon.isNotEmpty) ...[
            const Divider(height: 24),
            Row(
              children: [
                const Icon(Icons.timer_outlined,
                    size: 18, color: AppColors.warningText),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  'Closing soon (${insights.closingSoonCount})',
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            for (final j in insights.closingSoon.take(3))
              _ClosingSoonRow(job: j),
          ],
        ],
      ),
    );
  }

  _Step _profileStep(BuildContext context, int pct, List<String> missing) {
    void open() => context.push(ProfileView.routePath);
    if (pct >= 100) {
      return (
        state: _StepState.done,
        icon: Icons.person_outline_rounded,
        title: 'Profile complete',
        detail: 'Every required field is filled in.',
        onTap: open,
      );
    }
    final shown = missing.take(3).toList();
    final more = missing.length - shown.length;
    return (
      state: _StepState.todo,
      icon: Icons.person_outline_rounded,
      title: 'Complete your profile ($pct%)',
      detail: shown.isNotEmpty
          ? 'Still missing: ${shown.join(', ')}${more > 0 ? ' and $more more' : ''}.'
          : 'A complete profile ranks higher in employer searches.',
      onTap: open,
    );
  }

  _Step _resumeStep(BuildContext context) {
    void open() => context.push(ResumeView.routePath);
    final p = insights.primaryResume;
    if (p == null) {
      return (
        state: _StepState.todo,
        icon: Icons.description_outlined,
        title: 'Upload your resume',
        detail: 'It is sent with every application you make.',
        onTap: open,
      );
    }
    final score = p.atsScore;
    if (p.atsStatus == 'scored' && score != null) {
      return score >= 70
          ? (
              state: _StepState.done,
              icon: Icons.description_outlined,
              title: 'Resume ATS score $score/100',
              detail: '"${p.name}" reads well in applicant tracking systems.',
              onTap: open,
            )
          : (
              state: _StepState.todo,
              icon: Icons.description_outlined,
              title: 'Raise your resume ATS score ($score/100)',
              detail: 'Open your resume to see what to fix. Aim for 70+.',
              onTap: open,
            );
    }
    if (p.atsStatus == 'unreadable' || p.atsStatus == 'unsupported') {
      return (
        state: _StepState.todo,
        icon: Icons.description_outlined,
        title: 'Your resume could not be read',
        detail: 'Upload a text-based PDF or DOCX so tracking systems can read it.',
        onTap: open,
      );
    }
    return (
      state: _StepState.todo,
      icon: Icons.description_outlined,
      title: 'Check your resume ATS score',
      detail: 'Open your resumes and the score is calculated in seconds.',
      onTap: open,
    );
  }

  _Step _verificationStep(BuildContext context, int pct) {
    void open() => context.push(VerificationView.routePath);
    const icon = Icons.verified_outlined;
    return switch (insights.verificationStatus) {
      'verified' => (
          state: _StepState.done,
          icon: icon,
          title: 'Verified badge active',
          detail: 'Employers see the badge beside your name.',
          onTap: open,
        ),
      'pending' || 'under_review' => (
          state: _StepState.waiting,
          icon: icon,
          title: 'Verification under review',
          detail: 'You will be notified as soon as it is decided.',
          onTap: open,
        ),
      'additional_required' => (
          state: _StepState.todo,
          icon: icon,
          title: 'Verification needs more documents',
          detail: 'Upload what the reviewer asked for.',
          onTap: open,
        ),
      'rejected' => (
          state: _StepState.todo,
          icon: icon,
          title: 'Verification was not approved',
          detail: 'See the reason and submit again.',
          onTap: open,
        ),
      _ => (
          state: _StepState.todo,
          icon: icon,
          title: 'Get the verified badge',
          detail: pct >= 100
              ? 'Employers see a badge beside your name in every list.'
              : 'Unlocks once your profile is 100% complete.',
          onTap: pct >= 100 ? open : null,
        ),
    };
  }
}

class _StepRow extends StatelessWidget {
  final _Step step;
  const _StepRow({required this.step});

  @override
  Widget build(BuildContext context) {
    final (IconData mark, Color color) = switch (step.state) {
      _StepState.done => (Icons.check_circle_rounded, AppColors.success),
      _StepState.waiting => (Icons.hourglass_top_rounded, AppColors.warningText),
      _StepState.todo => (Icons.radio_button_unchecked_rounded, AppColors.subtle),
    };
    return InkWell(
      onTap: step.onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(mark, size: 20, color: color),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: AppText.label.copyWith(
                      fontWeight: FontWeight.w600,
                      color: step.state == _StepState.done
                          ? AppColors.body
                          : AppColors.title,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(step.detail, style: AppText.caption),
                ],
              ),
            ),
            if (step.onTap != null && step.state != _StepState.done)
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _ClosingSoonRow extends ConsumerWidget {
  final ClosingSoonJob job;
  const _ClosingSoonRow({required this.job});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    // /jobs/posts/{id}/ accepts the id as well as the slug.
    final result = await JobRepository(dio: ref.read(dioProvider))
        .getJobDetail(job.jobId.toString());
    if (!context.mounted) return;
    result.fold(
      (f) => context.showErrorSnackBar(f.message),
      (j) => context.push(JobDetailView.routePath, extra: j),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = job.timeLeft;
    return InkWell(
      onTap: () => _open(context, ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                          color: AppColors.title,
                          fontWeight: FontWeight.w600)),
                  Text(job.company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppStatusChip(
              label: left.text,
              tone: left.urgent ? AppTone.warning : AppTone.neutral,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Application pipeline ─────────────────────────────────────────────────────

class _PipelineCard extends StatelessWidget {
  final DashboardInsightsModel insights;
  const _PipelineCard({required this.insights});

  @override
  Widget build(BuildContext context) {
    final s = insights.stages;
    final total = insights.pipelineTotal;
    void applied() => context.push(AppliedJobsView.routePath);

    // Same rows/order/labels as web; optional rows hide at zero.
    // Tones match the Applications screens: progress = brand, offer =
    // success, not selected = error, waiting / withdrawn = neutral.
    final rows = <({String label, IconData icon, AppTone tone, int? value,
        bool optional, VoidCallback onTap})>[
      (label: 'Awaiting response', icon: Icons.schedule_rounded,
          tone: AppTone.neutral, value: s.awaiting,
          optional: false, onTap: applied),
      (label: 'Viewed by employer', icon: Icons.visibility_outlined,
          tone: AppTone.brand, value: s.viewed, optional: false, onTap: applied),
      (label: 'Shortlisted', icon: Icons.star_outline_rounded,
          tone: AppTone.brand, value: s.shortlisted,
          optional: false, onTap: applied),
      (label: 'Interview stage', icon: Icons.event_available_outlined,
          tone: AppTone.brand, value: s.interview, optional: false,
          onTap: () => context.push(InterviewInvitationsView.routePath)),
      (label: 'Offers', icon: Icons.celebration_outlined,
          tone: AppTone.success, value: s.offer,
          optional: false, onTap: applied),
      (label: 'Kept for future roles', icon: Icons.archive_outlined,
          tone: AppTone.brand, value: s.keptOnFile, optional: true,
          onTap: applied),
      (label: 'Not selected', icon: Icons.cancel_outlined,
          tone: AppTone.error, value: s.rejected,
          optional: false, onTap: applied),
      (label: 'Withdrawn', icon: Icons.undo_rounded,
          tone: AppTone.neutral, value: s.withdrawn,
          optional: true, onTap: applied),
    ].where((r) => !r.optional || (r.value ?? 0) > 0).toList();

    // Icon colour and bar fill per tone (bars are marks, so the mark
    // colours; neutral uses `subtle`).
    Color iconColor(AppTone t) => switch (t) {
          AppTone.brand => AppColors.brand950,
          AppTone.success => AppColors.success,
          AppTone.error => AppColors.error,
          _ => AppColors.muted,
        };
    Color barColor(AppTone t) => switch (t) {
          AppTone.brand => AppColors.brand600,
          AppTone.success => AppColors.success,
          AppTone.error => AppColors.error,
          _ => AppColors.subtle,
        };

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  total == 0
                      ? 'No applications yet'
                      : '$total application${total == 1 ? '' : 's'} so far',
                  style: AppText.label,
                ),
              ),
              if (insights.responseRate != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${insights.responseRate}%',
                      style: AppText.headline
                          .copyWith(color: AppColors.brand950, height: 1),
                    ),
                    const Text('response rate', style: AppText.caption),
                  ],
                ),
            ],
          ),
          if (insights.responseRate != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s4),
              child: Text(
                'Employers acted on ${insights.responded} of '
                '${insights.considered} applications (withdrawn not counted).',
                style: AppText.caption,
              ),
            ),
          const SizedBox(height: AppSpacing.s12),
          if (total == 0)
            const Text(
              'Apply to a job and you will see it move through each stage here.',
              style: AppText.caption,
            )
          else
            for (final r in rows)
              InkWell(
                onTap: r.value == null
                    ? () => context.push(PlansView.routePath)
                    : r.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                  child: Row(
                    children: [
                      Icon(r.icon, size: 18, color: iconColor(r.tone)),
                      const SizedBox(width: AppSpacing.s8),
                      SizedBox(
                        width: 130,
                        child: Text(r.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label),
                      ),
                      Expanded(
                        child: r.value == null
                            ? Row(
                                children: [
                                  const Icon(Icons.lock_outline_rounded,
                                      size: 14, color: AppColors.muted),
                                  const SizedBox(width: AppSpacing.s4),
                                  Flexible(
                                    child: Text(
                                        paymentsEnabled
                                            ? 'Upgrade to see'
                                            : 'Not available',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.caption),
                                  ),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: AppRadius.fullAll,
                                child: LinearProgressIndicator(
                                  value: total == 0 ? 0 : r.value! / total,
                                  minHeight: 8,
                                  color: barColor(r.tone),
                                  backgroundColor: AppColors.sunken,
                                ),
                              ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(
                          r.value == null ? '' : '${r.value}',
                          textAlign: TextAlign.right,
                          style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

// ── Weekly activity (12 weeks) ───────────────────────────────────────────────

class _WeeklyCard extends StatelessWidget {
  final List<({DateTime weekStart, int count})> weeks;
  const _WeeklyCard({required this.weeks});

  @override
  Widget build(BuildContext context) {
    final total = weeks.fold<int>(0, (s, w) => s + w.count);
    final thisWeek = weeks.isEmpty ? 0 : weeks.last.count;
    final lastWeek = weeks.length < 2 ? 0 : weeks[weeks.length - 2].count;
    final active = weeks.where((w) => w.count > 0).length;
    final max = weeks.fold<int>(0, (m, w) => w.count > m ? w.count : m);
    final fmt = DateFormat('d MMM');

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$thisWeek',
                style: AppText.headline.copyWith(color: AppColors.brand950),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'this week${lastWeek > 0 || thisWeek > 0 ? ' · $lastWeek last week' : ''}',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
          const Text('Applications sent per week, last 12 weeks',
              style: AppText.caption),
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            height: 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, w) in weeks.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s4),
                  Expanded(
                    child: Tooltip(
                      message:
                          'Week of ${fmt.format(w.weekStart)}: ${w.count}',
                      child: Container(
                        height: max == 0
                            ? 3
                            : (w.count / max * 76).clamp(3, 76).toDouble(),
                        decoration: BoxDecoration(
                          color: i == weeks.length - 1
                              ? AppColors.brand950
                              : w.count > 0
                                  ? AppColors.brand600
                                  : AppColors.border,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(3)),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (weeks.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(fmt.format(weeks.first.weekStart),
                    style: AppText.caption),
                const Text('This week', style: AppText.caption),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          Text(
            total == 0
                ? 'No applications in the last 12 weeks.'
                : '$total application${total == 1 ? '' : 's'} over 12 weeks; '
                    'you applied in $active of 12 weeks. Applying a little '
                    'every week keeps you in front of new openings.',
            style: AppText.caption.copyWith(color: AppColors.body),
          ),
        ],
      ),
    );
  }
}
