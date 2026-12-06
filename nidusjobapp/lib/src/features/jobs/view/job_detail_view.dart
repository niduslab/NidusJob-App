import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/key_insights_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/match_analysis_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_apply_sheet.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/profile_gate_notice.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/report_sheet.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';

bool _hasText(String? s) => s != null && s.trim().isNotEmpty;

class JobDetailView extends ConsumerStatefulWidget {
  static const routePath = '/jobs/detail';

  final JobModel job;

  const JobDetailView({super.key, required this.job});

  @override
  ConsumerState<JobDetailView> createState() => _JobDetailViewState();
}

class _JobDetailViewState extends ConsumerState<JobDetailView> {
  JobModel? _detailJob;
  bool _loadingDetail = false;
  bool _applyCheckLoading = false;
  bool _skillsExpanded = false;
  late bool _isSaved;

  KeyInsightsModel? _keyInsights;
  bool _loadingInsights = false;
  bool _insightsLocked = false;
  bool _isInsightsOpen = false;

  MatchAnalysisModel? _matchAnalysis;
  bool _loadingAnalysis = false;
  String? _analysisError;
  bool _analysisLocked = false;

  static const int _skillsMax = 8;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.job.isSaved;
    _fetchDetail();
  }

  Future<void> _loadKeyInsights() async {
    final jobId = int.tryParse(widget.job.id);
    if (jobId == null) return;
    setState(() => _loadingInsights = true);
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.getKeyInsights(jobId);
    if (!mounted) return;
    result.fold(
      (f) {
        final isPermission = f.message.toLowerCase().contains('permission') ||
            f.message.toLowerCase().contains('plan') ||
            f.code == '403';
        setState(() {
          _loadingInsights = false;
          _insightsLocked = isPermission;
          if (!isPermission) _isInsightsOpen = false;
        });
        if (!isPermission) context.showErrorSnackBar(f.message);
      },
      (insights) => setState(() {
        _loadingInsights = false;
        _keyInsights = insights;
      }),
    );
  }

  Future<void> _runMatchAnalysis() async {
    final jobId = int.tryParse(widget.job.id);
    if (jobId == null) return;
    setState(() {
      _loadingAnalysis = true;
      _analysisError = null;
      _analysisLocked = false;
    });
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.runMatchAnalysis(jobId);
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _loadingAnalysis = false;
        _analysisError = f.message;
        _analysisLocked = f.code == 'QUOTA_EXCEEDED';
      }),
      (analysis) => setState(() {
        _loadingAnalysis = false;
        _matchAnalysis = analysis;
      }),
    );
  }

  Future<void> _fetchDetail() async {
    final slug = widget.job.jobSlug;
    if (slug == null) return;
    setState(() => _loadingDetail = true);
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.getJobDetail(slug);
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() => _loadingDetail = false);
        if (f.code == '404') {
          ref.read(recommendedJobsProvider.notifier).removeJob(widget.job.id);
          context.showErrorSnackBar('This job is no longer available.');
          if (context.canPop()) context.pop();
          return;
        }
        context.showErrorSnackBar(f.message);
      },
      (detail) => setState(() {
        _detailJob = detail;
        _loadingDetail = false;
      }),
    );
  }

  Future<void> _showReportSheet(BuildContext context) async {
    final sent = await ReportSheet.show(
      context,
      title: 'Report Job',
      onSubmit: (reason, description) async {
        final result = await JobRepository(dio: ref.read(dioProvider))
            .reportJob(
          jobId: int.tryParse(widget.job.id) ?? 0,
          reason: reason,
          description: description,
        );
        return result.fold((f) => f.message, (_) => null);
      },
    );
    if (sent && context.mounted) {
      context.showSuccessSnackBar(
          'Report submitted. Thank you — we will review it shortly.');
    }
  }

  Future<void> _onToggleSave(String jobId) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaved = !_isSaved);
    final err = await ref.read(recommendedJobsProvider.notifier).toggleSave(jobId);
    if (!mounted) return;
    if (err != null) {
      setState(() => _isSaved = !_isSaved); // revert
      messenger.showErrorSnackBar(err);
      return;
    }
    context.showSaveToast(
      thing: SavedThing.job,
      saved: _isSaved,
      onUndo: () => _onToggleSave(jobId),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Track live save state from the shared recommendations list.
    // .cast<JobModel>() ensures the correct runtime element type even
    // when the provider is in its initial loading state.
    final state = ref.watch(recommendedJobsProvider);
    final liveFromList = state.items.cast<JobModel>().firstWhere(
      (j) => j.id == widget.job.id,
      orElse: () => widget.job,
    );

    final j = _detailJob ?? widget.job;
    // Profile below the admin-set minimum: say so before the user starts
    // the apply flow (the apply endpoint would refuse anyway).
    final gate = !j.isApplied &&
            j.isAcceptingApplications &&
            !j.isExternalApplication
        ? ref.watch(applyRequirementProvider).value
        : null;
    final profileBlocked = gate != null && !gate.canApply;
    // Detail API does not include company_logo — fall back to recommendation's logo
    final logoUrl = j.companyLogoUrl ?? widget.job.companyLogoUrl;
    final isSaved = _isSaved;
    // Match data only comes from the recommendation endpoint
    final matchPercent = widget.job.matchPercent;
    final scoreBreakdown = widget.job.scoreBreakdown;
    final unreadNotifs = ref.watch(notificationUnreadProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppHeader(
        title: 'Job details',
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.ios_share_rounded,
                size: 22, color: AppColors.title),
            onPressed: () {
              final job = _detailJob ?? widget.job;
              final slug = job.jobSlug ?? job.id;
              final url = 'https://nidusjob.com/jobs/$slug';
              Share.share(url, subject: '${job.title} at ${job.company}');
            },
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(NotificationsListView.routePath),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded,
                    size: 22, color: AppColors.title),
                if (unreadNotifs > 0)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: isSaved ? 'Saved' : 'Save job',
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 22,
              color: isSaved ? AppColors.brand950 : AppColors.title,
            ),
            onPressed: () => _onToggleSave(liveFromList.id),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                size: 22, color: AppColors.title),
            onSelected: (value) {
              if (value == 'report') _showReportSheet(context);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    const Icon(Icons.flag_outlined,
                        size: 20, color: AppColors.errorText),
                    const SizedBox(width: AppSpacing.s12),
                    Text('Report job',
                        style: AppText.label
                            .copyWith(color: AppColors.errorText)),
                  ],
                ),
              ),
            ],
          ),
        ],
        showBell: false,
      ),
      body: SafeArea(
        top: false,
        child: Column(
              children: [
                if (_loadingDetail)
                  LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                    color: AppColors.brand600,
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (j.categoryName != null) ...[
                        _CategoryChip(category: j.categoryName!),
                        const SizedBox(height: AppSpacing.s12),
                      ],
                      Text(j.title, style: AppText.headline),
                      const SizedBox(height: AppSpacing.s16),
                      _buildCompanyRow(j, logoUrl),
                      const SizedBox(height: AppSpacing.s16),
                      _buildMetaRow(j),
                      if (j.applicationDeadline != null) ...[
                        const SizedBox(height: AppSpacing.s12),
                        _buildDeadlineRow(j),
                      ],
                      if (j.numberOfPositions != null) ...[
                        const SizedBox(height: AppSpacing.s12),
                        _buildPositionsRow(j),
                      ],
                      if (_hasSalaryData(j)) ...[
                        const SizedBox(height: AppSpacing.s12),
                        _buildSalaryApplicantRow(j),
                      ],
                      if (matchPercent != null) ...[
                        const SizedBox(height: AppSpacing.s32),
                        _MatchInsightCard(
                          matchPercent: matchPercent,
                          scoreBreakdown: scoreBreakdown,
                        ),
                      ],
                      // Key Insights — lazy-loaded on first expand
                      const SizedBox(height: AppSpacing.s24),
                      _KeyInsightsCard(
                        isOpen: _isInsightsOpen,
                        isLoading: _loadingInsights,
                        isLocked: _insightsLocked,
                        insights: _keyInsights,
                        onToggle: () {
                          final opening = !_isInsightsOpen;
                          setState(() => _isInsightsOpen = opening);
                          if (opening && _keyInsights == null && !_loadingInsights && !_insightsLocked) {
                            _loadKeyInsights();
                          }
                        },
                        onUnlock: () => context.push(PlansView.routePath),
                      ),
                      // Match Analysis — on-demand AI analysis
                      const SizedBox(height: AppSpacing.s24),
                      _MatchAnalysisCard(
                        analysis: _matchAnalysis,
                        isLoading: _loadingAnalysis,
                        error: _analysisError,
                        locked: _analysisLocked,
                        onAnalyze: _runMatchAnalysis,
                        onUnlock: () => context.push(PlansView.routePath),
                        onRetry: () => setState(() {
                          _analysisError = null;
                          _analysisLocked = false;
                          _matchAnalysis = null;
                        }),
                      ),
                      if (j.skills.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.s32),
                        const Text('Required skills', style: AppText.title),
                        const SizedBox(height: AppSpacing.s12),
                        _buildSkillsSection(j.skills),
                      ],
                      if (j.educationFields.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.s24),
                        const Text('Education requirements', style: AppText.title),
                        const SizedBox(height: AppSpacing.s12),
                        Wrap(
                          spacing: AppSpacing.s8,
                          runSpacing: AppSpacing.s8,
                          children: j.educationFields
                              .map((e) => _EduChip(field: e))
                              .toList(),
                        ),
                      ],
                      if (j.description.isNotEmpty ||
                          j.rawDescription != null) ...[
                        const SizedBox(height: AppSpacing.s32),
                        const Text('Job description', style: AppText.title),
                        const SizedBox(height: AppSpacing.s12),
                        _HtmlDescriptionWidget(
                          rawHtml: j.rawDescription,
                          fallbackText: j.description,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.s32),
                    ],
                  ),
                ),
              ),
          // Apply bar — full width, pinned under the content (was a floating
          // pill that covered cards).
          Container(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            if (profileBlocked) ...[
              ProfileGateNotice(requirement: gate),
              const SizedBox(height: AppSpacing.s12),
            ],
            _ApplyButton(
              isApplied: j.isApplied,
              isAccepting: j.isAcceptingApplications,
              isExternal: j.isExternalApplication,
              isEmailApply: _hasText(j.externalApplicationEmail),
              profileBlocked: profileBlocked,
              loading: _applyCheckLoading || (_loadingDetail && j.isExternalApplication),
              onApply: () async {
                if (profileBlocked) {
                  await context.push(ProfileView.routePath);
                  // Check again with whatever they filled in.
                  if (mounted) ref.invalidate(applyRequirementProvider);
                  return;
                }
                // External application — never fall through to the internal
                // apply flow for these, even if the detail fetch (which
                // carries the real external_application_url/email) hasn't
                // resolved yet or failed.
                if (j.isExternalApplication) {
                  final email = j.externalApplicationEmail;
                  final isEmailApply = _hasText(email);
                  if (!isEmailApply && !_hasText(j.externalApplicationUrl)) {
                    context.showErrorSnackBar(
                        'Could not load the application details. Please try again.');
                    return;
                  }
                  final proceed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(isEmailApply ? 'Apply via Email' : 'Leaving NidusJob'),
                      content: Text(
                        isEmailApply
                            ? "This will open your email app to compose a message to "
                                "${j.company}. NidusJob won't process or track this "
                                "application."
                            : "You're about to apply on ${j.company}'s website. "
                                "NidusJob won't process or track this application.",
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Continue'),
                        ),
                      ],
                    ),
                  );
                  if (proceed != true || !mounted) return;

                  if (isEmailApply) {
                    final uri = Uri(
                      scheme: 'mailto',
                      path: email,
                      queryParameters: {'subject': 'Application for ${j.title}'},
                    );
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    } else if (context.mounted) {
                      context.showErrorSnackBar('No email app found on this device.');
                    }
                    return;
                  }

                  final uri = Uri.tryParse(j.externalApplicationUrl!);
                  if (uri == null) return;
                  // Fire-and-forget click tracking
                  JobRepository(dio: ref.read(dioProvider))
                      .trackExternalLinkClick(j.id, j.externalApplicationUrl!);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else if (context.mounted) {
                    context.showErrorSnackBar('Could not open the link.');
                  }
                  return;
                }

                // Internal application — existing 3-step sheet flow
                setState(() => _applyCheckLoading = true);
                final appRepo = ApplicationsRepository(dio: ref.read(dioProvider));
                final result = await appRepo.checkIfApplied(widget.job.id);
                if (!context.mounted) return;
                setState(() => _applyCheckLoading = false);

                final alreadyApplied = result.fold((_) => false, (v) => v);
                if (alreadyApplied) {
                  setState(() => (_detailJob ?? widget.job).isApplied = true);
                  ref.read(recommendedJobsProvider.notifier).markApplied(widget.job.id);
                  context.showErrorSnackBar('You have already applied to this job.');
                  return;
                }

                final applied = await JobApplySheet.show(context, j);
                if (!mounted) return;
                if (applied) {
                  setState(() => (_detailJob ?? widget.job).isApplied = true);
                  ref
                      .read(recommendedJobsProvider.notifier)
                      .markApplied(widget.job.id);
                }
              },
            ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  }

  bool _hasSalaryData(JobModel j) =>
      j.salaryMin != null ||
      j.salaryMax != null ||
      (j.applicantCount != null && j.applicantCount! > 0);

  Widget _buildCompanyRow(JobModel j, String? logoUrl) {
    final effectiveSlug = j.companySlug ?? j.companyId?.toString();
    final canNavigate = effectiveSlug != null;
    return GestureDetector(
      onTap: canNavigate
          ? () => context.push(
                CompanyDetailView.routePath,
                extra: CompanyModel(
                  id: j.companyId ?? 0,
                  slug: effectiveSlug,
                  name: j.company,
                  logoUrl: logoUrl,
                ),
              )
          : null,
      child: Row(
        children: [
          JobCompanyLogo(url: logoUrl, name: j.company),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(j.company,
                    style: AppText.label.copyWith(
                        color: AppColors.title, fontWeight: FontWeight.w600)),
                if (j.location.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(j.location, style: AppText.caption),
                ],
              ],
            ),
          ),
          if (canNavigate)
            const Icon(Icons.chevron_right_rounded,
                size: 20, color: AppColors.muted),
        ],
      ),
    );
  }

  Widget _buildMetaRow(JobModel j) {
    final parts = <String>[j.jobType];
    if (j.workType != null) parts.add(j.workType!);
    if (j.experienceLevel != null) parts.add(j.experienceLevel!);
    return Wrap(
      // Center the separator dots on the text line.
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AppSpacing.s4,
      children: parts
          .expand((p) => [
                Text(p, style: AppText.body.copyWith(color: AppColors.muted)),
                if (p != parts.last)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                    child: Icon(Icons.circle, size: 4, color: AppColors.subtle),
                  ),
              ])
          .toList(),
    );
  }

  Widget _buildDeadlineRow(JobModel j) {
    final d = j.applicationDeadline!;
    final dateStr = '${d.day} ${_monthName(d.month)} ${d.year}';
    // Compare calendar days — the API's days_until_deadline floors at 0, so
    // a passed deadline used to show "0d left".
    final now = DateTime.now();
    final days = DateTime(d.year, d.month, d.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    final (String label, Color fg, Color bg) = days < 0
        ? ('Expired', AppColors.errorText, AppColors.errorSoft)
        : days == 0
            ? ('Last day', AppColors.warningText, AppColors.warningSoft)
            : ('${days}d left', AppColors.warningText, AppColors.warningSoft);
    return _InfoRow(
      icon: Icons.calendar_today_outlined,
      text: 'Deadline: $dateStr',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: AppRadius.smAll),
        child: Text(label,
            style: AppText.micro.copyWith(color: fg, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildPositionsRow(JobModel j) {
    final n = j.numberOfPositions!;
    return _InfoRow(
      icon: Icons.work_outline,
      text: '$n open position${n > 1 ? 's' : ''}',
    );
  }

  Widget _buildSalaryApplicantRow(JobModel j) {
    final hasSalary = j.salaryMin != null || j.salaryMax != null;
    final hasCount = j.applicantCount != null && j.applicantCount! > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasCount)
          _InfoRow(
            icon: Icons.people_outline,
            text: '${j.applicantCount} applicant'
                '${j.applicantCount == 1 ? '' : 's'}',
          ),
        if (hasSalary) ...[
          if (hasCount) const SizedBox(height: 10),
          Text(j.salaryDisplay,
              style: AppText.subtitle.copyWith(color: AppColors.brand950)),
        ],
      ],
    );
  }

  Widget _buildSkillsSection(List<String> skills) {
    final hasMore = skills.length > _skillsMax;
    final displayed =
        _skillsExpanded ? skills : skills.take(_skillsMax).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: displayed.map((s) => _SkillChip(skill: s)).toList(),
        ),
        if (hasMore) ...[
          const SizedBox(height: AppSpacing.s4),
          TextButton(
            onPressed: () =>
                setState(() => _skillsExpanded = !_skillsExpanded),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 40),
            ),
            child: Text(
              _skillsExpanded
                  ? 'See less'
                  : 'See ${skills.length - _skillsMax} more',
            ),
          ),
        ],
      ],
    );
  }

  String _monthName(int m) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][m];
}

// ── Info row (deadline / positions / applicants share one style) ─────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? trailing;

  const _InfoRow({required this.icon, required this.text, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 10),
        Flexible(child: Text(text, style: AppText.body)),
        if (trailing != null) ...[const SizedBox(width: AppSpacing.s8), trailing!],
      ],
    );
  }
}

// ── Category chip ─────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String category;
  const _CategoryChip({required this.category});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: const BoxDecoration(
        color: AppColors.brand50,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(category,
          style: AppText.label.copyWith(
              color: AppColors.brand950, fontWeight: FontWeight.w600)),
    );
  }
}

// ── Education chip ────────────────────────────────────────────────────────────

class _EduChip extends StatelessWidget {
  final String field;
  const _EduChip({required this.field});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Text(field, style: AppText.label),
    );
  }
}

// ── Floating apply button (pill, bottom-right) ───────────────────────────────

class _ApplyButton extends StatelessWidget {
  final bool isApplied;
  final bool isAccepting;
  final bool isExternal;
  final bool isEmailApply;
  final bool loading;
  final bool profileBlocked;
  final VoidCallback onApply;

  const _ApplyButton({
    required this.isApplied,
    required this.isAccepting,
    required this.onApply,
    this.isExternal = false,
    this.isEmailApply = false,
    this.loading = false,
    this.profileBlocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final String label;

    if (isApplied) {
      icon = Icons.check_rounded;
      label = 'Applied';
    } else if (!isAccepting) {
      icon = Icons.block_outlined;
      label = 'Closed';
    } else if (isExternal && isEmailApply) {
      icon = Icons.mail_outline_rounded;
      label = 'Apply via email';
    } else if (isExternal) {
      icon = Icons.open_in_new_rounded;
      label = 'Apply on company site';
    } else if (profileBlocked) {
      icon = Icons.arrow_forward_rounded;
      label = 'Complete profile to apply';
    } else {
      icon = Icons.arrow_forward_rounded;
      label = 'Apply now';
    }

    final disabled = isApplied || !isAccepting || loading;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: disabled ? null : onApply,
        style: FilledButton.styleFrom(
          // "Applied" reads as a success state, not a greyed-out error.
          disabledBackgroundColor:
              isApplied ? AppColors.mint50 : AppColors.sunken,
          disabledForegroundColor:
              isApplied ? AppColors.successText : AppColors.muted,
        ),
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.surface,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  const SizedBox(width: AppSpacing.s8),
                  Icon(icon, size: 20),
                ],
              ),
      ),
    );
  }
}

// ── Match insight card ────────────────────────────────────────────────────────

class _MatchInsightCard extends StatelessWidget {
  final int matchPercent;
  final Map<String, double>? scoreBreakdown;

  const _MatchInsightCard({
    required this.matchPercent,
    this.scoreBreakdown,
  });

  @override
  Widget build(BuildContext context) {
    final score = matchPercent / 100.0;
    final label = matchPercent >= 85
        ? 'Strong match'
        : matchPercent >= 70
            ? 'Good match'
            : 'Partial match';

    final skillsPct = scoreBreakdown != null
        ? scoreBreakdown!['skills_score']!.round()
        : (matchPercent * 0.90).round();
    final educationPct = scoreBreakdown != null
        ? scoreBreakdown!['education_score']!.round()
        : (matchPercent * 1.05).clamp(0, 100).round();
    final experiencePct = scoreBreakdown != null
        ? scoreBreakdown!['experience_score']!.round()
        : (matchPercent * 0.95).round();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Match insight', style: AppText.title),
          const SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CustomPaint(
                  painter: _MatchScorePainter(score),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('$matchPercent%', style: AppText.title),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(label, style: AppText.caption),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s24),
              Expanded(
                child: Column(
                  children: [
                    _row('Skills match', '$skillsPct%'),
                    const SizedBox(height: AppSpacing.s12),
                    _row('Education match', '$educationPct%'),
                    const SizedBox(height: AppSpacing.s12),
                    _row('Experience match', '$experiencePct%'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Row(
        children: [
          Expanded(child: Text(label, style: AppText.label)),
          const SizedBox(width: AppSpacing.s8),
          Text(value,
              style: AppText.label.copyWith(
                  color: AppColors.title, fontWeight: FontWeight.w600)),
        ],
      );
}

/// Score ring: `border` track, `brand600` arc (a mark, never text).
class _MatchScorePainter extends CustomPainter {
  final double percentage;
  const _MatchScorePainter(this.percentage);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0);
    canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * percentage.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = AppColors.brand600
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _MatchScorePainter old) =>
      old.percentage != percentage;
}

// ── Key Insights card ─────────────────────────────────────────────────────────

class _KeyInsightsCard extends StatelessWidget {
  final bool isOpen;
  final bool isLoading;
  final bool isLocked;
  final KeyInsightsModel? insights;
  final VoidCallback onToggle;
  final VoidCallback onUnlock;

  const _KeyInsightsCard({
    required this.isOpen,
    required this.isLoading,
    required this.isLocked,
    required this.insights,
    required this.onToggle,
    required this.onUnlock,
  });

  @override
  Widget build(BuildContext context) {
    final hasApplied = insights?.hasApplied ?? false;
    return AppCard(
      padding: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Row(
                children: [
                  const Icon(Icons.bar_chart_rounded,
                      size: 20, color: AppColors.brand950),
                  const SizedBox(width: AppSpacing.s8),
                  const Flexible(
                    child: Text('Key insights', style: AppText.title),
                  ),
                  if (hasApplied) ...[
                    const SizedBox(width: AppSpacing.s8),
                    const AppStatusChip(
                        label: 'Applied', tone: AppTone.success),
                  ],
                  const Spacer(),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: AppMotion.base,
                    curve: AppMotion.enter,
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 24, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: isLoading
                  ? _buildSkeleton()
                  : isLocked
                      ? _LockedNotice(
                          message:
                              'Key insights are not included in your current plan.',
                          onUnlock: onUnlock,
                        )
                      : insights != null
                          ? _buildContent(insights!)
                          : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 120, height: 14),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(height: 14),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(height: 14),
        SizedBox(height: AppSpacing.s12),
        SkeletonBox(width: 200, height: 14),
      ],
    );
  }

  Widget _buildContent(KeyInsightsModel data) {
    final ji = data.jobInsights;
    final yi = data.yourInsights;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ji != null) _buildJobOverview(ji),
        if (yi != null && data.hasApplied) ...[
          if (ji != null) ...[
            const SizedBox(height: AppSpacing.s16),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.s16),
          ],
          _buildYourProfile(yi, ji),
        ],
      ],
    );
  }

  Widget _buildJobOverview(JobInsightsData ji) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Job overview'),
        const SizedBox(height: AppSpacing.s8),
        _InsightTile(
          icon: Icons.local_fire_department_outlined,
          label: 'Competition',
          trailing: _CompetitionBadge(level: ji.competitionLevel),
        ),
        _InsightTile(
          icon: Icons.trending_up_rounded,
          label: 'Applicants per position',
          trailing: _Value(ji.applicationsPerPosition.toStringAsFixed(1)),
        ),
        if (ji.avgAtsScore > 0)
          _InsightTile(
            icon: Icons.gps_fixed_rounded,
            label: 'Average ATS score',
            trailing: _Value('${ji.avgAtsScore}%'),
          ),
        if (ji.avgApplicantExperience > 0)
          _InsightTile(
            icon: Icons.school_outlined,
            label: 'Average experience',
            trailing: _Value(
                '${ji.avgApplicantExperience.toStringAsFixed(1)} yrs'),
          ),
        const SizedBox(height: AppSpacing.s16),
        const _SectionLabel('Applicant counts'),
        const SizedBox(height: AppSpacing.s12),
        _ApplicantCountChart(ji: ji),
      ],
    );
  }

  Widget _buildYourProfile(YourInsightsData yi, JobInsightsData? ji) {
    final expMax = math.max(
          yi.yourExperienceYears,
          ji?.avgApplicantExperience ?? 0.0,
        ) *
        1.35;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Your application'),
        const SizedBox(height: AppSpacing.s8),
        _InsightTile(
          icon: Icons.electric_bolt_rounded,
          label: 'Status',
          trailing: _StatusBadge(status: yi.applicationStatus),
        ),
        _InsightTile(
          icon: Icons.calendar_month_outlined,
          label: 'Applied on',
          trailing:
              _Value(yi.appliedDate != null ? _fmtDate(yi.appliedDate!) : '—'),
        ),
        _InsightTile(
          icon: Icons.schedule_rounded,
          label: 'Days since applied',
          trailing: _Value(
              '${yi.daysSinceApplied} day${yi.daysSinceApplied == 1 ? '' : 's'}'),
        ),
        _InsightTile(
          icon: Icons.visibility_outlined,
          label: 'Profile viewed',
          trailing: yi.profileViewed
              ? const AppStatusChip(label: 'Yes', tone: AppTone.success)
              : const AppStatusChip(label: 'Not yet'),
        ),
        _InsightTile(
          icon: Icons.calendar_today_outlined,
          label: 'Viewed on',
          trailing: _Value(
            yi.profileViewedAt != null ? _fmtDate(yi.profileViewedAt!) : '—',
            muted: yi.profileViewedAt == null,
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        if (yi.yourAtsMatchScore > 0 || yi.avgAtsOfOthers > 0) ...[
          _ComparisonBars(
            title: 'ATS score (%)',
            delta: yi.yourAtsVsAvg,
            deltaUnit: '% vs avg',
            rows: [
              if (yi.yourAtsMatchScore > 0)
                _BarData('You', yi.yourAtsMatchScore.toDouble(), 100.0, true),
              if (yi.avgAtsOfOthers > 0)
                _BarData('Others avg', yi.avgAtsOfOthers.toDouble(), 100.0,
                    false),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
        if (yi.yourExperienceYears > 0 ||
            (ji?.avgApplicantExperience ?? 0) > 0) ...[
          _ComparisonBars(
            title: 'Experience (yrs)',
            delta: yi.yourExperienceVsAvg.round(),
            deltaUnit: ' yrs vs avg',
            rows: [
              if (yi.yourExperienceYears > 0)
                _BarData('You', yi.yourExperienceYears, expMax, true),
              if ((ji?.avgApplicantExperience ?? 0) > 0)
                _BarData('Avg', ji!.avgApplicantExperience, expMax, false),
            ],
            formatValue: (v) => '${v.toStringAsFixed(1)} yrs',
          ),
        ],
      ],
    );
  }

  /// "8 Nov 2026" (design system date format).
  static String _fmtDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

// ── Key Insights helper widgets ───────────────────────────────────────────────

/// "Not in your plan" block shared by Key insights and AI match analysis.
class _LockedNotice extends StatelessWidget {
  final String message;
  final VoidCallback onUnlock;

  const _LockedNotice({required this.message, required this.onUnlock});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.lock_outline_rounded, size: 28, color: AppColors.muted),
        const SizedBox(height: AppSpacing.s8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: AppSpacing.s16),
        FilledButton(
          onPressed: onUnlock,
          child: const Text('Unlock with a plan'),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: AppText.label
            .copyWith(color: AppColors.title, fontWeight: FontWeight.w600));
  }
}

/// Right-hand value of an insight row.
class _Value extends StatelessWidget {
  final String text;
  final bool muted;
  const _Value(this.text, {this.muted = false});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: AppText.label.copyWith(
          color: muted ? AppColors.subtle : AppColors.title,
          fontWeight: FontWeight.w600,
        ),
      );
}

class _InsightTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;

  const _InsightTile({
    required this.icon,
    required this.label,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4 + 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: AppSpacing.s8),
          Expanded(child: Text(label, style: AppText.label)),
          const SizedBox(width: AppSpacing.s8),
          trailing,
        ],
      ),
    );
  }
}

/// Application status — same tones as the Applications screens.
class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (tone, label) = switch (status.toLowerCase()) {
      'shortlisted' => (AppTone.brand, 'Shortlisted'),
      'rejected' => (AppTone.error, 'Rejected'),
      'interview_scheduled' => (AppTone.brand, 'Interview scheduled'),
      'hired' || 'accepted' => (AppTone.success, 'Hired'),
      'under_review' => (AppTone.brand, 'Under review'),
      'withdrawn' => (AppTone.neutral, 'Withdrawn'),
      _ => (AppTone.neutral, 'Submitted'),
    };
    return AppStatusChip(label: label, tone: tone);
  }
}

class _BarData {
  final String label;
  final double value;
  final double max;
  final bool isPrimary;
  const _BarData(this.label, this.value, this.max, this.isPrimary);
}

/// You vs others: `brand600` bar for you, `subtle` for the average.
class _ComparisonBars extends StatelessWidget {
  final String title;
  final int delta;
  final String deltaUnit;
  final List<_BarData> rows;
  final String Function(double)? formatValue;

  const _ComparisonBars({
    required this.title,
    required this.delta,
    required this.deltaUnit,
    required this.rows,
    this.formatValue,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final sign = delta >= 0 ? '+' : '';
    final fmtVal = formatValue ?? (double v) => '${v.round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title,
                  style: AppText.caption.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600)),
            ),
            AppStatusChip(
              label: '$sign$delta$deltaUnit',
              tone: delta >= 0 ? AppTone.success : AppTone.error,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        ...rows.map((r) {
          final fillRatio =
              (r.max > 0 ? r.value / r.max : 0.0).clamp(0.0, 1.0);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  child: Text(r.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: AppRadius.fullAll,
                    child: Container(
                      height: 10,
                      color: AppColors.sunken,
                      child: FractionallySizedBox(
                        widthFactor: fillRatio,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: BoxDecoration(
                            color: r.isPrimary
                                ? AppColors.brand600
                                : AppColors.subtle,
                            borderRadius: AppRadius.fullAll,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                SizedBox(
                  width: 56,
                  child: Text(fmtVal(r.value),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      style: AppText.caption.copyWith(
                          color: AppColors.title,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

/// Six small bars (total, views, shortlisted…), `brand600`.
class _ApplicantCountChart extends StatelessWidget {
  final JobInsightsData ji;
  const _ApplicantCountChart({required this.ji});

  @override
  Widget build(BuildContext context) {
    final bars = [
      ('Total', ji.totalApplications),
      ('Views', ji.profileViewsCount),
      ('Shortlisted', ji.shortlistedCount),
      ('Interviews', ji.interviewScheduledCount),
      ('24 h', ji.recentApplications24h),
      ('7 days', ji.recentApplications7d),
    ];
    final maxVal = bars.map((b) => b.$2).reduce(math.max).toDouble();
    final displayMax = maxVal < 1 ? 1.0 : maxVal;
    const chartH = 90.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: bars.map((b) {
        final ratio = b.$2 / displayMax;
        final barH = math.max(ratio * chartH, b.$2 > 0 ? 4.0 : 0.0);
        return Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: chartH + 18,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (b.$2 > 0)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${b.$2}',
                            style: AppText.micro
                                .copyWith(color: AppColors.title)),
                      ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Container(
                        height: barH,
                        decoration: const BoxDecoration(
                          color: AppColors.brand600,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(b.$1,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: AppText.micro.copyWith(fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _CompetitionBadge extends StatelessWidget {
  final String level;
  const _CompetitionBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final (tone, label) = switch (level.toLowerCase()) {
      'high' => (AppTone.error, 'High'),
      'low' => (AppTone.success, 'Low'),
      _ => (AppTone.warning, 'Medium'),
    };
    return AppStatusChip(label: label, tone: tone);
  }
}

// ── Match Analysis card ───────────────────────────────────────────────────────

class _MatchAnalysisCard extends StatelessWidget {
  final MatchAnalysisModel? analysis;
  final bool isLoading;
  final String? error;
  final bool locked;
  final VoidCallback onAnalyze;
  final VoidCallback onUnlock;
  final VoidCallback onRetry;

  const _MatchAnalysisCard({
    required this.analysis,
    required this.isLoading,
    required this.error,
    required this.locked,
    required this.onAnalyze,
    required this.onUnlock,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 20, color: AppColors.brand950),
              const SizedBox(width: AppSpacing.s8),
              const Expanded(
                child: Text('AI match analysis', style: AppText.title),
              ),
              if (analysis != null)
                _MatchLevelBadge(
                  score: analysis!.matchScore,
                  level: analysis!.matchLevel,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          if (isLoading)
            _buildLoading()
          else if (locked)
            _LockedNotice(
              message: error ??
                  "You've used all your AI match analyses for this billing cycle.",
              onUnlock: onUnlock,
            )
          else if (error != null)
            _buildError()
          else if (analysis != null)
            _buildResult(analysis!)
          else
            _buildPrompt(),
        ],
      ),
    );
  }

  Widget _buildPrompt() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Get a detailed AI analysis of how your profile and resume match this role — including strengths, gaps, and recommendations.',
          style: AppText.body,
        ),
        const SizedBox(height: AppSpacing.s8),
        const Text(
          "Uses one match analysis from your plan's monthly allowance.",
          style: AppText.caption,
        ),
        const SizedBox(height: AppSpacing.s16),
        FilledButton(
          onPressed: onAnalyze,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Analyze my fit'),
              SizedBox(width: AppSpacing.s8),
              Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.s12),
        child: Column(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                  color: AppColors.brand600, strokeWidth: 2.5),
            ),
            SizedBox(height: AppSpacing.s12),
            Text('Analyzing your profile…', style: AppText.caption),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(error!,
            style: AppText.label.copyWith(color: AppColors.errorText)),
        const SizedBox(height: AppSpacing.s12),
        OutlinedButton.icon(
          onPressed: onAnalyze,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Try again'),
        ),
      ],
    );
  }

  Widget _buildResult(MatchAnalysisModel a) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Score ring row
        Row(
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: CustomPaint(
                painter: _MatchScorePainter(a.matchScore / 100.0),
                child: Center(
                  child: Text('${a.matchScore}%', style: AppText.subtitle),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Text(
                _matchLevelLabel(a.matchLevel),
                style: AppText.subtitle
                    .copyWith(color: _matchLevelTone(a.matchLevel).text),
              ),
            ),
          ],
        ),
        if (a.strengths.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s16),
          const _SectionLabel('Strengths'),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: a.strengths
                .map((s) => _AnalysisChip(text: s, tone: AppTone.success))
                .toList(),
          ),
        ],
        if (a.missingSkills.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s16),
          const _SectionLabel('Missing skills'),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: a.missingSkills
                .map((s) => _AnalysisChip(text: s, tone: AppTone.error))
                .toList(),
          ),
        ],
        if (a.weaknesses.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s16),
          const _SectionLabel('Areas to improve'),
          const SizedBox(height: AppSpacing.s8),
          ...a.weaknesses.map(
            (w) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                          color: AppColors.muted, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(child: Text(w, style: AppText.body)),
                ],
              ),
            ),
          ),
        ],
        if (a.recommendations.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s16),
          const _SectionLabel('Recommendations'),
          const SizedBox(height: AppSpacing.s8),
          Text(a.recommendations, style: AppText.body),
        ],
      ],
    );
  }

  static String _matchLevelLabel(String level) =>
      switch (level.toUpperCase()) {
        'EXCELLENT' => 'Excellent match',
        'GOOD' => 'Good match',
        'PARTIAL' => 'Partial match',
        'LOW' => 'Low match',
        _ => level,
      };

  static AppTone _matchLevelTone(String level) =>
      switch (level.toUpperCase()) {
        'EXCELLENT' => AppTone.success,
        'GOOD' => AppTone.brand,
        'PARTIAL' => AppTone.warning,
        'LOW' => AppTone.error,
        _ => AppTone.neutral,
      };
}

class _MatchLevelBadge extends StatelessWidget {
  final int score;
  final String level;
  const _MatchLevelBadge({required this.score, required this.level});

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(
      label: '$score%',
      tone: _MatchAnalysisCard._matchLevelTone(level),
      icon: Icons.bolt_rounded,
    );
  }
}

/// Strength / missing-skill phrase: soft status fill, wraps onto more lines
/// when the phrase is long (unlike the one-line status chip).
class _AnalysisChip extends StatelessWidget {
  final String text;
  final AppTone tone;
  const _AnalysisChip({required this.text, required this.tone});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: tone.soft, borderRadius: AppRadius.smAll),
      child: Text(text, style: AppText.label.copyWith(color: tone.text)),
    );
  }
}

// ── Skill chip ────────────────────────────────────────────────────────────────

/// Required skill: neutral chip (`sunken` fill, `body` text).
class _SkillChip extends StatelessWidget {
  final String skill;
  const _SkillChip({required this.skill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(skill, style: AppText.label),
    );
  }
}

// ── HTML description renderer ─────────────────────────────────────────────────
//
// Parses the job_description HTML into typed blocks and renders each one.
// Structure handled: <p>, <ul><li>, ## Section headings, <strong> inline bold.
// Sections "Skills" and "Experience Level" are skipped (already shown above).

sealed class _DescBlock {}

class _HeadingBlock extends _DescBlock {
  final String text;
  _HeadingBlock(this.text);
}

class _ParaBlock extends _DescBlock {
  final String html;
  _ParaBlock(this.html);
}

class _BulletBlock extends _DescBlock {
  final List<String> items; // raw HTML per item (may contain <strong>)
  _BulletBlock(this.items);
}

class _HtmlDescriptionWidget extends StatelessWidget {
  final String? rawHtml;
  final String fallbackText;

  const _HtmlDescriptionWidget({
    required this.rawHtml,
    required this.fallbackText,
  });

  static const _bodyStyle = AppText.body;

  // These sections duplicate the skills chips / meta row — skip them.
  static const _skipSections = {'Skills', 'Experience Level'};

  @override
  Widget build(BuildContext context) {
    final html = rawHtml;
    if (html == null || !html.contains('<')) {
      return Text(fallbackText.isNotEmpty ? fallbackText : html ?? '',
          style: _bodyStyle);
    }

    final blocks = _parseHtml(html);
    if (blocks.isEmpty) return Text(fallbackText, style: _bodyStyle);

    final widgets = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (i > 0) {
        widgets.add(SizedBox(
            height: block is _HeadingBlock ? AppSpacing.s24 : AppSpacing.s8));
      }
      widgets.add(_renderBlock(block));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _renderBlock(_DescBlock block) {
    if (block is _HeadingBlock) {
      return Text(block.text, style: AppText.subtitle);
    }
    if (block is _BulletBlock) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: block.items
            .map((item) => _BulletRow(html: item, style: _bodyStyle))
            .toList(),
      );
    }
    // _ParaBlock
    return _RichText(html: (block as _ParaBlock).html, style: _bodyStyle);
  }

  static List<_DescBlock> _parseHtml(String raw) {
    // Strip span tags, keep their text content
    final cleaned = raw.replaceAllMapped(
      RegExp(r'<span[^>]*>([\s\S]*?)</span>'),
      (m) => m.group(1) ?? '',
    );

    // A "## Heading" only needs a single preceding newline (matches the
    // website's section regex) — a blank-line split here missed sections
    // whenever the backend joined them with a single \n, collapsing every
    // section into one wall of text under the first heading found.
    final headingRe = RegExp(r'(?:^|\n)##\s*([^\n]*)');
    final matches = headingRe.allMatches(cleaned).toList();
    final blocks = <_DescBlock>[];

    final introEnd = matches.isEmpty ? cleaned.length : matches.first.start;
    final intro = cleaned.substring(0, introEnd).trim();
    if (intro.isNotEmpty) _extractContentBlocks(intro, blocks);

    for (var i = 0; i < matches.length; i++) {
      final m = matches[i];
      final heading = m.group(1)!.replaceAll(':', '').trim();
      if (_skipSections.contains(heading)) continue;

      if (heading.isNotEmpty) blocks.add(_HeadingBlock(heading));

      final contentEnd =
          i + 1 < matches.length ? matches[i + 1].start : cleaned.length;
      final content = cleaned.substring(m.end, contentEnd).trim();
      if (content.isNotEmpty) _extractContentBlocks(content, blocks);
    }

    return blocks;
  }

  // Parses <p> paragraphs and <ul> lists from a chunk of HTML.
  static void _extractContentBlocks(String chunk, List<_DescBlock> out) {
    final pattern = RegExp(
      r'<ul>([\s\S]*?)</ul>|<p>([\s\S]*?)</p>',
      multiLine: true,
    );

    bool anyMatch = false;
    for (final m in pattern.allMatches(chunk)) {
      anyMatch = true;
      if (m.group(1) != null) {
        // <ul> block — extract <li> items
        final items = RegExp(r'<li>([\s\S]*?)</li>')
            .allMatches(m.group(1)!)
            .map((li) => li.group(1)!)
            .where((s) => _plainText(s).isNotEmpty)
            .toList();
        if (items.isNotEmpty) out.add(_BulletBlock(items));
      } else if (m.group(2) != null) {
        final text = _plainText(m.group(2)!);
        if (text.isNotEmpty) out.add(_ParaBlock(m.group(2)!));
      }
    }

    // If no HTML tags matched, treat the whole chunk as plain text
    if (!anyMatch) {
      final plain = _plainText(chunk);
      if (plain.isNotEmpty) out.add(_ParaBlock(chunk));
    }
  }

  static String _plainText(String html) => html
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

// ── Inline rich-text paragraph (handles <strong> → bold) ─────────────────────

class _RichText extends StatelessWidget {
  final String html;
  final TextStyle style;
  const _RichText({required this.html, required this.style});

  @override
  Widget build(BuildContext context) {
    final spans = _buildSpans(html, style);
    if (spans.length == 1) {
      final s = spans.first;
      if (s is TextSpan && s.style == null) {
        return Text(s.text ?? '', style: style);
      }
    }
    return Text.rich(TextSpan(style: style, children: spans));
  }

  static List<InlineSpan> _buildSpans(String html, TextStyle base) {
    // Strip structural tags, keep <strong>
    final stripped = html
        .replaceAllMapped(
            RegExp(r'<span[^>]*>([\s\S]*?)</span>'),
            (m) => m.group(1) ?? '')
        .replaceAll(RegExp(r'</?(?:p|li|ul|ol)(?:\s[^>]*)?>'), '');

    final spans = <InlineSpan>[];
    final boldRe = RegExp(r'<strong>([\s\S]*?)</strong>');
    int last = 0;

    for (final m in boldRe.allMatches(stripped)) {
      if (m.start > last) {
        final t = _plain(stripped.substring(last, m.start));
        if (t.isNotEmpty) spans.add(TextSpan(text: t));
      }
      final t = _plain(m.group(1)!);
      if (t.isNotEmpty) {
        spans.add(TextSpan(
            text: t,
            style: base.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.title)));
      }
      last = m.end;
    }

    if (last < stripped.length) {
      final t = _plain(stripped.substring(last));
      if (t.isNotEmpty) spans.add(TextSpan(text: t));
    }

    if (spans.isEmpty) {
      final t = _plain(stripped);
      if (t.isNotEmpty) spans.add(TextSpan(text: t));
    }

    return spans;
  }

  // No .trim() — preserves spaces around inline <strong> tags
  static String _plain(String s) => s
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\s+'), ' ');
}

// ── Bullet list row ───────────────────────────────────────────────────────────

class _BulletRow extends StatelessWidget {
  final String html;
  final TextStyle style;
  const _BulletRow({required this.html, required this.style});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                  color: AppColors.brand600, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(child: _RichText(html: html, style: style)),
        ],
      ),
    );
  }
}
