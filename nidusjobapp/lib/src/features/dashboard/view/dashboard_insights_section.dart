import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text_styles.dart';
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
import 'package:url_launcher/url_launcher.dart';

const _teal = Color(0xFF004744);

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
        const SizedBox(height: 24),
        const Text('Next Steps', style: AppTextStyles.heading2),
        const SizedBox(height: 12),
        _NextStepsCard(insights: insights),
        const SizedBox(height: 24),
        const Text('Application Pipeline', style: AppTextStyles.heading2),
        const SizedBox(height: 12),
        _PipelineCard(insights: insights),
        const SizedBox(height: 24),
        const Text('Application Activity', style: AppTextStyles.heading2),
        const SizedBox(height: 12),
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
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
      ),
      child: child,
    );
  }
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
      _verificationStep(pct),
    ];
    final done = steps.where((s) => s.state == _StepState.done).length;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Do these to get noticed by employers',
                  style: TextStyle(fontSize: 13, color: AppColors.grey600),
                ),
              ),
              Text(
                '$done/${steps.length} done',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final s in steps) _StepRow(step: s),
          if (insights.closingSoon.isNotEmpty) ...[
            const Divider(height: 24),
            Row(
              children: [
                const Icon(Icons.timer_outlined,
                    size: 18, color: Color(0xFFC2410C)),
                const SizedBox(width: 8),
                Text(
                  'Closing soon (${insights.closingSoonCount})',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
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

  /// Verification lives on the web for now — the todo step opens it there.
  _Step _verificationStep(int pct) {
    void openWeb() => launchUrl(
          Uri.parse('https://nidusjob.com/jobseeker/verification'),
          mode: LaunchMode.externalApplication,
        );
    const icon = Icons.verified_outlined;
    return switch (insights.verificationStatus) {
      'verified' => (
          state: _StepState.done,
          icon: icon,
          title: 'Verified badge active',
          detail: 'Employers see the badge beside your name.',
          onTap: null,
        ),
      'pending' || 'under_review' => (
          state: _StepState.waiting,
          icon: icon,
          title: 'Verification under review',
          detail: 'You will be notified as soon as it is decided.',
          onTap: null,
        ),
      'additional_required' => (
          state: _StepState.todo,
          icon: icon,
          title: 'Verification needs more documents',
          detail: 'Upload what the reviewer asked for on nidusjob.com.',
          onTap: openWeb,
        ),
      'rejected' => (
          state: _StepState.todo,
          icon: icon,
          title: 'Verification was not approved',
          detail: 'See the reason and submit again on nidusjob.com.',
          onTap: openWeb,
        ),
      _ => (
          state: _StepState.todo,
          icon: icon,
          title: 'Get the verified badge',
          detail: pct >= 100
              ? 'Employers see a badge beside your name. Apply on nidusjob.com.'
              : 'Unlocks once your profile is 100% complete.',
          onTap: pct >= 100 ? openWeb : null,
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
      _StepState.done => (Icons.check_circle_rounded, const Color(0xFF16A34A)),
      _StepState.waiting => (Icons.hourglass_top_rounded, const Color(0xFFB7791F)),
      _StepState.todo => (Icons.radio_button_unchecked_rounded, AppColors.grey400),
    };
    return InkWell(
      onTap: step.onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(mark, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: step.state == _StepState.done
                          ? AppColors.grey600
                          : AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(step.detail,
                      style: TextStyle(
                          fontSize: 12, height: 1.35, color: AppColors.grey500)),
                ],
              ),
            ),
            if (step.onTap != null && step.state != _StepState.done)
              Icon(Icons.chevron_right_rounded, color: AppColors.grey400),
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
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  Text(job.company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 12, color: AppColors.grey500)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: left.urgent
                    ? const Color(0xFFFFEDD5)
                    : AppColors.grey100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                left.text,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: left.urgent
                      ? const Color(0xFFC2410C)
                      : AppColors.grey600,
                ),
              ),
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
    final rows = <({String label, IconData icon, Color color, int? value,
        bool optional, VoidCallback onTap})>[
      (label: 'Awaiting response', icon: Icons.schedule_rounded,
          color: const Color(0xFF6A7282), value: s.awaiting,
          optional: false, onTap: applied),
      (label: 'Viewed by employer', icon: Icons.visibility_outlined,
          color: _teal, value: s.viewed, optional: false, onTap: applied),
      (label: 'Shortlisted', icon: Icons.star_outline_rounded,
          color: const Color(0xFFB7791F), value: s.shortlisted,
          optional: false, onTap: applied),
      (label: 'Interview stage', icon: Icons.event_available_outlined,
          color: _teal, value: s.interview, optional: false,
          onTap: () => context.push(InterviewInvitationsView.routePath)),
      (label: 'Offers', icon: Icons.celebration_outlined,
          color: const Color(0xFF008459), value: s.offer,
          optional: false, onTap: applied),
      (label: 'Kept for future roles', icon: Icons.archive_outlined,
          color: _teal, value: s.keptOnFile, optional: true, onTap: applied),
      (label: 'Not selected', icon: Icons.cancel_outlined,
          color: const Color(0xFFC2410C), value: s.rejected,
          optional: false, onTap: applied),
      (label: 'Withdrawn', icon: Icons.undo_rounded,
          color: const Color(0xFF6A7282), value: s.withdrawn,
          optional: true, onTap: applied),
    ].where((r) => !r.optional || (r.value ?? 0) > 0).toList();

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
                  style: TextStyle(fontSize: 13, color: AppColors.grey600),
                ),
              ),
              if (insights.responseRate != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${insights.responseRate}%',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _teal,
                        height: 1,
                      ),
                    ),
                    Text('response rate',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.grey500)),
                  ],
                ),
            ],
          ),
          if (insights.responseRate != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Employers acted on ${insights.responded} of '
                '${insights.considered} applications (withdrawn not counted).',
                style: TextStyle(fontSize: 11, color: AppColors.grey500),
              ),
            ),
          const SizedBox(height: 10),
          if (total == 0)
            Text(
              'Apply to a job and you will see it move through each stage here.',
              style: TextStyle(fontSize: 12, color: AppColors.grey500),
            )
          else
            for (final r in rows)
              InkWell(
                onTap: r.value == null
                    ? () => context.push(PlansView.routePath)
                    : r.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(r.icon, size: 18, color: r.color),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 130,
                        child: Text(r.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13, color: AppColors.grey700)),
                      ),
                      Expanded(
                        child: r.value == null
                            ? Row(
                                children: [
                                  Icon(Icons.lock_outline_rounded,
                                      size: 13, color: AppColors.grey500),
                                  const SizedBox(width: 4),
                                  Text('Upgrade to see',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.grey500)),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: total == 0 ? 0 : r.value! / total,
                                  minHeight: 8,
                                  color: r.color,
                                  backgroundColor: AppColors.grey100,
                                ),
                              ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(
                          r.value == null ? '' : '${r.value}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800),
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
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: _teal),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'this week${lastWeek > 0 || thisWeek > 0 ? ' · $lastWeek last week' : ''}',
                  style: TextStyle(fontSize: 12, color: AppColors.grey500),
                ),
              ),
            ],
          ),
          Text('Applications sent per week, last 12 weeks',
              style: TextStyle(fontSize: 11, color: AppColors.grey500)),
          const SizedBox(height: 14),
          SizedBox(
            height: 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, w) in weeks.indexed) ...[
                  if (i > 0) const SizedBox(width: 4),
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
                              ? _teal
                              : w.count > 0
                                  ? _teal.withValues(alpha: 0.45)
                                  : AppColors.grey200,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (weeks.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(fmt.format(weeks.first.weekStart),
                    style: TextStyle(fontSize: 10, color: AppColors.grey500)),
                Text('This week',
                    style: TextStyle(fontSize: 10, color: AppColors.grey500)),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(
            total == 0
                ? 'No applications in the last 12 weeks.'
                : '$total application${total == 1 ? '' : 's'} over 12 weeks; '
                    'you applied in $active of 12 weeks. Applying a little '
                    'every week keeps you in front of new openings.',
            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }
}
