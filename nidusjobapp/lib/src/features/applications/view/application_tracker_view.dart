import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_tracker_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/applications/view/application_detail_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/plan_access.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

// Shown in the app by owner decision (2026-11-07). Web still hides it
// (SHOW_HIRING_PIPELINE = false in ApplicationTrackerPage.tsx, reason not
// documented) — set false here to match web again.
const _kShowHiringPipeline = true;

String _ago(DateTime? dt, {String never = 'Not yet'}) {
  if (dt == null) return never;
  final d = DateTime.now().difference(dt);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays < 7) return '${d.inDays} d ago';
  return DateFormat('d MMM y').format(dt);
}

final _labelStrong = AppText.label.copyWith(
  color: AppColors.title,
  fontWeight: FontWeight.w600,
);

class ApplicationTrackerView extends ConsumerStatefulWidget {
  final String applicationId;

  const ApplicationTrackerView({super.key, required this.applicationId});

  static const routePath = '/applications/:id/tracker';
  static String pathFor(String id) => '/applications/$id/tracker';

  @override
  ConsumerState<ApplicationTrackerView> createState() =>
      _ApplicationTrackerViewState();
}

class _ApplicationTrackerViewState
    extends ConsumerState<ApplicationTrackerView> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Keep "HR last active" and view counts fresh, like the web (60 s).
    _poll = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) {
        ref.invalidate(applicationTrackerProvider(widget.applicationId));
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.applicationId;
    final gate = planFlagAccess(
      ref.watch(subscriptionProvider).asData?.value,
      (plan) => plan.antiGhostingTrackerEnabled,
    );
    final header = ref.watch(applicationDetailProvider(id)).asData?.value;

    final Widget body;
    if (!gate.allowed) {
      body = _Locked(access: gate);
    } else {
      final async = ref.watch(applicationTrackerProvider(id));
      body = async.when(
        // Keep showing the previous data during the 60 s background refresh.
        skipLoadingOnRefresh: true,
        loading: () => const _TrackerSkeleton(),
        error: (e, _) => e is Failure && e.code == kPlanLocked
            ? const _Locked(
                access: PlanAccess(PlanAccessReason.notInPlan))
            : SizedBox(
                height: 360,
                child: AppErrorState(
                  message: 'Could not load the tracker. Please try again.',
                  onRetry: () =>
                      ref.invalidate(applicationTrackerProvider(id)),
                ),
              ),
        data: (t) => _TrackerBody(tracker: t),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Application status', showBell: false),
      body: RefreshIndicator(
        color: AppColors.brand950,
        onRefresh: () async {
          ref.invalidate(applicationTrackerProvider(id));
          await ref.read(subscriptionProvider.notifier).refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s32 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            if (header != null) ...[
              Text(header.detail.jobTitle, style: AppText.headline),
              const SizedBox(height: AppSpacing.s4),
              Text(
                [
                  header.detail.companyName,
                  if (header.detail.appliedAt != null)
                    'Applied ${DateFormat('d MMM y').format(header.detail.appliedAt!)}',
                ].where((s) => s.isNotEmpty).join(' · '),
                style: AppText.label,
              ),
              const SizedBox(height: AppSpacing.s8),
              Align(
                alignment: Alignment.centerLeft,
                child: ApplicationStatusChip(status: header.detail.status),
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
            body,
          ],
        ),
      ),
    );
  }
}

// ── Locked (plan doesn't include the tracker) ────────────────────────────────

class _Locked extends StatelessWidget {
  final PlanAccess access;
  const _Locked({required this.access});

  @override
  Widget build(BuildContext context) {
    const preview = [
      'Applied successfully',
      'Resume reviewed by employer',
      'Candidate matching pool',
      'Interview phase',
    ];
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A faded peek at the timeline behind the lock.
          Opacity(
            opacity: 0.45,
            child: Column(
              children: [
                for (final (i, label) in preview.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                    child: Row(
                      children: [
                        _StageDot(
                          state: i == 0 ? _Stage.done : _Stage.upcoming,
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Text(label, style: AppText.body),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: const BoxDecoration(
              color: AppColors.sunken,
              borderRadius: AppRadius.mdAll,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded,
                        size: 18, color: AppColors.brand950),
                    const SizedBox(width: AppSpacing.s8),
                    Text(
                      access.reason == PlanAccessReason.noSubscription
                          ? 'Subscription required'
                          : 'Upgrade to unlock',
                      style: AppText.subtitle,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  'See when employers view your resume, where you rank, and '
                  'how active the hiring team is. Live Application Tracker '
                  'is available on Standard and Professional plans.',
                  style: AppText.body,
                ),
                const SizedBox(height: AppSpacing.s12),
                FilledButton(
                  onPressed: () => context.push(PlansView.routePath),
                  child: const Text('View plans'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Unlocked content ─────────────────────────────────────────────────────────

class _TrackerBody extends StatelessWidget {
  final ApplicationTrackerModel tracker;
  const _TrackerBody({required this.tracker});

  @override
  Widget build(BuildContext context) {
    final t = tracker;
    final h = t.jobHealth;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (h.isClosed)
          const _Notice(
            icon: Icons.block_rounded,
            text: 'Closed: the hiring team has closed this role. Keep looking!',
            tone: AppTone.neutral,
          )
        else if (h.isEmployerSleeping)
          const _Notice(
            icon: Icons.bedtime_outlined,
            text: "Sleeping: this employer hasn't been active on this job "
                'post for 2+ weeks.',
            tone: AppTone.warning,
          ),
        _Section(title: 'Progress', child: _Timeline(tracker: t)),
        _Section(
          title: 'Employer engagement',
          subtitle: 'Anonymized — no recruiter identity shared',
          child: Column(
            children: [
              _EngagementRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  bucket: t.profileViews),
              _EngagementRow(
                  icon: Icons.description_outlined,
                  label: 'Resume',
                  bucket: t.resumeViews),
              _EngagementRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Cover letter',
                  bucket: t.coverLetterViews),
            ],
          ),
        ),
        if (t.statusLog.isNotEmpty)
          _Section(
            title: 'Status history',
            subtitle: 'Every change the employer made to your application',
            child: Column(
              children: [
                for (final (i, s) in t.statusLog.indexed)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == t.statusLog.length - 1
                                ? AppColors.brand950
                                : AppColors.borderStrong,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Text(
                            applicationStatusText(s.status),
                            style: _labelStrong,
                          ),
                        ),
                        Text(
                          s.changedAt == null
                              ? ''
                              : DateFormat('d MMM, h:mm a')
                                  .format(s.changedAt!),
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (t.ai.available && t.ai.yourScore != null)
          _Section(
            title: 'AI evaluation score',
            subtitle: 'The employer ran an AI screening on all applicants '
                'for this job · ${t.ai.scoredCandidates} '
                'candidate${t.ai.scoredCandidates == 1 ? '' : 's'} scored · '
                '${t.ai.sourceLabel}',
            child: _AiScore(ai: t.ai),
          ),
        if (_kShowHiringPipeline)
          _Section(
            title: 'Hiring pipeline',
            subtitle: 'Where the employer has moved candidates for this job',
            child: _PipelineBars(pipeline: t.pipeline),
          ),
        _Section(
          title: 'Job health',
          child: Column(
            children: [
              _StatRow(
                icon: Icons.groups_outlined,
                label: 'Total applicants',
                value: '${h.totalApplicants}',
              ),
              _StatRow(
                icon: Icons.bolt_rounded,
                label: 'HR last active on post',
                value: h.hrLastActiveAt != null &&
                        DateTime.now().difference(h.hrLastActiveAt!) <=
                            const Duration(minutes: 10)
                    ? 'Active now'
                    : _ago(h.hrLastActiveAt, never: 'No activity yet'),
              ),
              _StatRow(
                icon: Icons.event_outlined,
                label: 'Estimated selection window',
                value: h.isClosed
                    ? 'Closed'
                    : h.daysUntilDeadline != null
                        ? '${h.daysUntilDeadline} days left'
                        : 'No deadline',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Stage { done, current, upcoming }

/// Timeline mark: done = `brand600` disc with a check, current = `brand950`
/// ring, upcoming = `border-strong` ring.
class _StageDot extends StatelessWidget {
  final _Stage state;
  const _StageDot({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == _Stage.done ? AppColors.brand600 : AppColors.surface,
        border: switch (state) {
          _Stage.done => null,
          _Stage.current => Border.all(color: AppColors.brand950, width: 3),
          _Stage.upcoming =>
            Border.all(color: AppColors.borderStrong, width: 2),
        },
      ),
      child: state == _Stage.done
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.surface)
          : null,
    );
  }
}

class _Timeline extends StatelessWidget {
  final ApplicationTrackerModel tracker;
  const _Timeline({required this.tracker});

  @override
  Widget build(BuildContext context) {
    final stages = tracker.timeline;
    final current = tracker.currentStageIndex;
    return Column(
      children: [
        for (final (i, s) in stages.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      _StageDot(
                        state: s.reached
                            ? _Stage.done
                            : i == current
                                ? _Stage.current
                                : _Stage.upcoming,
                      ),
                      if (i < stages.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: s.reached
                                ? AppColors.brand600
                                : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            s.label,
                            style: _labelStrong.copyWith(
                              color: s.reached || i == current
                                  ? AppColors.title
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                        if (s.reachedAt != null)
                          Text(
                            DateFormat('d MMM, h:mm a').format(s.reachedAt!),
                            style: AppText.caption,
                          ),
                        if (rankBucketLabel(s.rankBucket).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.s4),
                            child: AppStatusChip(
                              label: rankBucketLabel(s.rankBucket),
                              tone: AppTone.brand,
                              icon: Icons.trending_up_rounded,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EngagementRow extends StatefulWidget {
  final IconData icon;
  final String label;
  final EngagementBucket bucket;

  const _EngagementRow({
    required this.icon,
    required this.label,
    required this.bucket,
  });

  @override
  State<_EngagementRow> createState() => _EngagementRowState();
}

class _EngagementRowState extends State<_EngagementRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.bucket;
    return Column(
      children: [
        InkWell(
          onTap: b.history.isEmpty ? null : () => setState(() => _open = !_open),
          borderRadius: AppRadius.smAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            child: Row(
              children: [
                AppIconTile(widget.icon),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.label} viewed ${b.count} time${b.count == 1 ? '' : 's'}',
                        style: _labelStrong,
                      ),
                      Text(
                        'Last viewed: ${_ago(b.lastViewedAt)}',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                if (b.viewedToday)
                  const AppStatusChip(
                    label: 'Active today',
                    tone: AppTone.success,
                  ),
                if (b.history.isNotEmpty)
                  Icon(
                    _open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.muted,
                  ),
              ],
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(left: 52, bottom: AppSpacing.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final dt in b.history.take(10))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      DateFormat('d MMM y, h:mm a').format(dt),
                      style: AppText.caption.copyWith(color: AppColors.body),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One row per stage: label, proportional bar, count — same layout for all.
class _PipelineBars extends StatelessWidget {
  final List<({String label, int count})> pipeline;
  const _PipelineBars({required this.pipeline});

  @override
  Widget build(BuildContext context) {
    final max = pipeline.fold<int>(0, (m, p) => p.count > m ? p.count : m);
    return Column(
      children: [
        for (final p in pipeline)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    p.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label,
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: AppRadius.fullAll,
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : p.count / max,
                      minHeight: 8,
                      color: p.label == 'Rejected'
                          ? AppColors.error
                          : p.label == 'Hired'
                              ? AppColors.success
                              : AppColors.brand600,
                      backgroundColor: AppColors.sunken,
                    ),
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${p.count}',
                    textAlign: TextAlign.right,
                    style: _labelStrong,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Same layout as the web: score + vs-average, a lowest→highest range bar
/// with your position and the average tick, and a folded explanation.
class _AiScore extends StatefulWidget {
  final AiEvaluation ai;
  const _AiScore({required this.ai});

  @override
  State<_AiScore> createState() => _AiScoreState();
}

class _AiScoreState extends State<_AiScore> {
  bool _explain = false;

  // Weights used by the backend scorer (from the web explainer).
  static const _factors = [
    ('Resume relevance', 0.35,
        'How closely your resume content matches the job description'),
    ('Skills match', 0.30, 'Your skills vs the skills required in the job post'),
    ('Experience match', 0.20,
        'Your years of experience vs what the role asks for'),
    ('Education match', 0.15, 'Your education level vs the job requirement'),
  ];

  static String _fmt(double? v) {
    if (v == null) return '—';
    return v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final ai = widget.ai;
    final you = ai.yourScore!;
    final avg = ai.average;
    final lo = ai.lowest ?? you;
    final hi = ai.highest ?? you;
    double pos(double v) => hi > lo ? ((v - lo) / (hi - lo)).clamp(0, 1) : 1;
    final above = avg == null || you >= avg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(_fmt(you), style: AppText.display),
            const SizedBox(width: AppSpacing.s8),
            Text('your score', style: AppText.caption),
            if (avg != null) ...[
              const SizedBox(width: AppSpacing.s8),
              Flexible(
                child: Text(
                  '${(you - avg).abs().toStringAsFixed(1)} '
                  '${above ? 'above' : 'below'} average',
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: above ? AppColors.successText : AppColors.warningText,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        // Range bar: track, average tick, your dot.
        LayoutBuilder(
          builder: (_, c) {
            final w = c.maxWidth;
            return SizedBox(
              height: 18,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.sunken,
                      borderRadius: AppRadius.fullAll,
                    ),
                  ),
                  if (avg != null)
                    Positioned(
                      left: (pos(avg) * w - 1).clamp(0, w - 2),
                      child: Container(
                          width: 2, height: 16, color: AppColors.muted),
                    ),
                  Positioned(
                    left: (pos(you) * w - 8).clamp(0, w - 16),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.brand950,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 3),
                        boxShadow: AppShadows.card,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.s4),
        DefaultTextStyle(
          style: AppText.caption,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Lowest ${_fmt(ai.lowest)}'),
              if (avg != null) Text('Avg ${_fmt(avg)}'),
              Text('Highest ${_fmt(ai.highest)}'),
            ],
          ),
        ),
        const Divider(height: AppSpacing.s24),
        InkWell(
          onTap: () => setState(() => _explain = !_explain),
          borderRadius: AppRadius.smAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 18, color: AppColors.muted),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    'How is this score calculated?',
                    style: AppText.label.copyWith(
                      color: AppColors.brand700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  _explain
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
        if (_explain) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(
            'The AI compares your application against this job post. '
            'Four factors drive the score:',
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.s12),
          for (final (label, weight, hint) in _factors)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(label, style: _labelStrong)),
                      Text('${(weight * 100).round()}%', style: _labelStrong),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  ClipRRect(
                    borderRadius: AppRadius.fullAll,
                    child: LinearProgressIndicator(
                      value: weight,
                      minHeight: 4,
                      color: AppColors.brand600,
                      backgroundColor: AppColors.sunken,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(hint, style: AppText.caption),
                ],
              ),
            ),
          Text(
            'If the job has screening questions, your answers also factor '
            'into the final score.',
            style: AppText.caption.copyWith(color: AppColors.body),
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: const BoxDecoration(
              color: AppColors.sunken,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline_rounded,
                    size: 18, color: AppColors.brand600),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    'Tip: mirror the exact skills and keywords from the job '
                    'post in your resume — resume relevance and skills match '
                    'carry 65% of the score.',
                    style: AppText.caption.copyWith(color: AppColors.body),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.muted),
          const SizedBox(width: AppSpacing.s12),
          Expanded(child: Text(label, style: AppText.label)),
          Text(value, style: _labelStrong),
        ],
      ),
    );
  }
}

/// Inline notice above the timeline. "Sleeping employer" (ghosting) is a
/// warning; "closed" is neutral.
class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;
  final AppTone tone;
  const _Notice({required this.icon, required this.text, required this.tone});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: tone.soft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tone.text),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              text,
              style: AppText.label.copyWith(
                color: tone.text,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget child;

  const _Section({this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) Text(title!, style: AppText.title),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!, style: AppText.caption),
              ),
            if (title != null) const SizedBox(height: AppSpacing.s12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Placeholder sections while the tracker loads.
class _TrackerSkeleton extends StatelessWidget {
  const _TrackerSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget stage() => const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.s16),
          child: Row(
            children: [
              SkeletonBox(width: 22, height: 22, radius: AppRadius.fullAll),
              SizedBox(width: AppSpacing.s12),
              SkeletonBox(width: 170, height: 14),
            ],
          ),
        );
    return Column(
      children: [
        _Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBox(width: 90, height: 16),
              const SizedBox(height: AppSpacing.s16),
              for (var i = 0; i < 4; i++) stage(),
            ],
          ),
        ),
        const _Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 160, height: 16),
              SizedBox(height: AppSpacing.s16),
              SkeletonBox(height: 40),
              SizedBox(height: AppSpacing.s12),
              SkeletonBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }
}
