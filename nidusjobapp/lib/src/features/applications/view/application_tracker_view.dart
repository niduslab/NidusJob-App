import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_tracker_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/subscription/model/plan_access.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

const _green = Color(0xFF22C55E);

// Shown in the app by owner decision (2026-11-07). Web still hides it
// (SHOW_HIRING_PIPELINE = false in ApplicationTrackerPage.tsx, reason not
// documented) — set false here to match web again.
const _kShowHiringPipeline = true;
const _amber = Color(0xFFF59E0B);

String _ago(DateTime? dt, {String never = 'Not yet'}) {
  if (dt == null) return never;
  final d = DateTime.now().difference(dt);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays < 7) return '${d.inDays} d ago';
  return DateFormat('d MMM y').format(dt);
}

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
        loading: () => const Padding(
          padding: EdgeInsets.only(top: 60),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
        error: (e, _) => e is Failure && e.code == kPlanLocked
            ? const _Locked(
                access: PlanAccess(PlanAccessReason.notInPlan))
            : Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Column(
                  children: [
                    Text(
                      'Could not load the tracker. Please try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.grey600),
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(applicationTrackerProvider(id)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
        data: (t) => _TrackerBody(tracker: t),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Application Status', showBell: false),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(applicationTrackerProvider(id));
          await ref.read(subscriptionProvider.notifier).refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            if (header != null) ...[
              Text(
                header.detail.jobTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  header.detail.companyName,
                  if (header.detail.appliedAt != null)
                    'Applied ${DateFormat('d MMM y').format(header.detail.appliedAt!)}',
                ].where((s) => s.isNotEmpty).join(' · '),
                style: TextStyle(fontSize: 13, color: AppColors.grey600),
              ),
              const SizedBox(height: 16),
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
      'Applied Successfully',
      'Resume Reviewed by Employer',
      'Candidate Matching Pool',
      'Interview Phase',
    ];
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: 0.4,
            child: Column(
              children: [
                for (final (i, label) in preview.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == 0 ? _green : AppColors.grey300,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(label, style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded,
                        size: 18, color: Color(0xFF92400E)),
                    const SizedBox(width: 8),
                    Text(
                      access.reason == PlanAccessReason.noSubscription
                          ? 'Subscription required'
                          : 'Upgrade to unlock',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'See when employers view your resume, where you rank, and '
                  'how active the hiring team is. Live Application Tracker '
                  'is available on Standard and Professional plans.',
                  style: TextStyle(
                      fontSize: 13, height: 1.4, color: Color(0xFF92400E)),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => context.push(PlansView.routePath),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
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
          )
        else if (h.isEmployerSleeping)
          const _Notice(
            icon: Icons.bedtime_outlined,
            text: "Sleeping: this employer hasn't been active on this job "
                'post for 2+ weeks.',
          ),
        _Section(title: 'Progress', child: _Timeline(tracker: t)),
        _Section(
          title: 'Employer Engagement',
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
            title: 'Status History',
            subtitle: 'Every change the employer made to your application',
            child: Column(
              children: [
                for (final (i, s) in t.statusLog.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 10,
                          color: i == t.statusLog.length - 1
                              ? _amber
                              : AppColors.grey400,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            applicationStatusLabel(s.status),
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          s.changedAt == null
                              ? ''
                              : DateFormat('d MMM, h:mm a')
                                  .format(s.changedAt!),
                          style: TextStyle(
                              fontSize: 12, color: AppColors.grey500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (t.ai.available && t.ai.yourScore != null)
          _Section(
            title: 'AI Evaluation Score',
            subtitle: 'The employer ran an AI screening on all applicants '
                'for this job · ${t.ai.scoredCandidates} '
                'candidate${t.ai.scoredCandidates == 1 ? '' : 's'} scored · '
                '${t.ai.sourceLabel}',
            child: _AiScore(ai: t.ai),
          ),
        if (_kShowHiringPipeline)
        _Section(
          title: 'Hiring Pipeline',
          subtitle: 'Where the employer has moved candidates for this job',
          child: _PipelineBars(pipeline: t.pipeline),
        ),
        _Section(
          title: 'Job Health',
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
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: s.reached
                              ? _green
                              : i == current
                                  ? _amber
                                  : AppColors.grey300,
                        ),
                        child: s.reached
                            ? const Icon(Icons.check_rounded,
                                size: 14, color: Colors.white)
                            : null,
                      ),
                      if (i < stages.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: s.reached ? _green : AppColors.grey200,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: s.reached || i == current
                                ? AppColors.black87
                                : AppColors.grey400,
                          ),
                        ),
                        if (s.reachedAt != null)
                          Text(
                            DateFormat('d MMM, h:mm a').format(s.reachedAt!),
                            style: TextStyle(
                                fontSize: 12, color: AppColors.grey500),
                          ),
                        if (rankBucketLabel(s.rankBucket).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                rankBucketLabel(s.rankBucket),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFB45309),
                                ),
                              ),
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
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(widget.icon, size: 20, color: AppColors.primaryDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.label} viewed ${b.count} time${b.count == 1 ? '' : 's'}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Last viewed: ${_ago(b.lastViewedAt)}',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.grey500),
                      ),
                    ],
                  ),
                ),
                if (b.viewedToday)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'ACTIVE TODAY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                if (b.history.isNotEmpty)
                  Icon(
                    _open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.grey400,
                  ),
              ],
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(left: 30, bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final dt in b.history.take(10))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      DateFormat('d MMM y, h:mm a').format(dt),
                      style: TextStyle(fontSize: 12, color: AppColors.grey600),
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
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 92,
                  child: Text(
                    p.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: AppColors.grey700),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : p.count / max,
                      minHeight: 8,
                      color: p.label == 'Rejected'
                          ? Colors.red.shade300
                          : p.label == 'Hired'
                              ? _green
                              : AppColors.primary,
                      backgroundColor: AppColors.grey100,
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text(
                    '${p.count}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.black87,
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
            Text(
              _fmt(you),
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: AppColors.black87,
              ),
            ),
            const SizedBox(width: 8),
            Text('your score',
                style: TextStyle(fontSize: 12, color: AppColors.grey500)),
            if (avg != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${(you - avg).abs().toStringAsFixed(1)} '
                  '${above ? 'above' : 'below'} average',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: above
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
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
                    decoration: BoxDecoration(
                      color: AppColors.grey100,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  if (avg != null)
                    Positioned(
                      left: (pos(avg) * w - 1).clamp(0, w - 2),
                      child: Container(
                          width: 2, height: 16, color: AppColors.grey500),
                    ),
                  Positioned(
                    left: (pos(you) * w - 8).clamp(0, w - 16),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        DefaultTextStyle(
          style: TextStyle(fontSize: 11, color: AppColors.grey500),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Lowest ${_fmt(ai.lowest)}'),
              if (avg != null) Text('Avg ${_fmt(avg)}'),
              Text('Highest ${_fmt(ai.highest)}'),
            ],
          ),
        ),
        const Divider(height: 28),
        InkWell(
          onTap: () => setState(() => _explain = !_explain),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 16, color: AppColors.grey600),
              const SizedBox(width: 6),
              Text(
                'How is this score calculated?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey600,
                ),
              ),
              Icon(
                _explain
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 18,
                color: AppColors.grey500,
              ),
            ],
          ),
        ),
        if (_explain) ...[
          const SizedBox(height: 12),
          Text(
            'The AI compares your application against this job post. '
            'Four factors drive the score:',
            style: TextStyle(fontSize: 13, color: AppColors.grey700),
          ),
          const SizedBox(height: 10),
          for (final (label, weight, hint) in _factors)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.black87,
                          ),
                        ),
                      ),
                      Text(
                        '${(weight * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: weight,
                      minHeight: 4,
                      color: const Color(0xFF3D7068),
                      backgroundColor: AppColors.grey100,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(hint,
                      style:
                          TextStyle(fontSize: 11, color: AppColors.grey500)),
                ],
              ),
            ),
          Text(
            'If the job has screening questions, your answers also factor '
            'into the final score.',
            style: TextStyle(fontSize: 12, color: AppColors.grey600),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded,
                    size: 16, color: Color(0xFF0F766E)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tip: mirror the exact skills and keywords from the job '
                    'post in your resume — resume relevance and skills match '
                    'carry 65% of the score.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF0F766E)),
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF0F766E)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 13, color: AppColors.grey600)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Notice({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF475569)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF334155))),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Text(
              title!,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.black87,
              ),
            ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(subtitle!,
                  style: TextStyle(fontSize: 12, color: AppColors.grey500)),
            ),
          if (title != null) const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
