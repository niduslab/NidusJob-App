import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text_styles.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/key_insights_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/match_analysis_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_apply_sheet.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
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

  static const _reportReasons = [
    'Misleading job description',
    'Scam or fraudulent posting',
    'Inappropriate content',
    'Duplicate posting',
    'Expired job',
    'Other',
  ];

  Future<void> _showReportSheet(BuildContext context) async {
    String? selectedReason;
    final detailsCtrl = TextEditingController();
    bool loading = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Report Job',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Help us keep the platform safe',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.grey500)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _reportReasons.map((reason) {
                      final selected = selectedReason == reason;
                      return GestureDetector(
                        onTap: () =>
                            setModalState(() => selectedReason = reason),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primaryDark
                                : AppColors.grey100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primaryDark
                                  : AppColors.grey200,
                            ),
                          ),
                          child: Text(reason,
                              style: TextStyle(
                                fontSize: 13,
                                color: selected
                                    ? Colors.white
                                    : AppColors.grey700,
                              )),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: detailsCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Additional details (optional)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.grey200),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: loading || selectedReason == null
                          ? null
                          : () async {
                              setModalState(() => loading = true);
                              final repo = JobRepository(
                                  dio: ref.read(dioProvider));
                              final jobIdInt =
                                  int.tryParse(widget.job.id) ?? 0;
                              final err = await repo.reportJob(
                                jobId: jobIdInt,
                                reason: selectedReason!,
                                details: detailsCtrl.text.trim(),
                              );
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              err.fold(
                                (f) => ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                        SnackBar(content: Text(f.message))),
                                (_) => ScaffoldMessenger.of(context)
                                    .showSnackBar(const SnackBar(
                                        content: Text(
                                            'Report submitted. Thank you.'))),
                              );
                            },
                      child: loading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                          : const Text('Submit Report'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    detailsCtrl.dispose();
  }

  Future<void> _onToggleSave(String jobId) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaved = !_isSaved);
    final err = await ref.read(recommendedJobsProvider.notifier).toggleSave(jobId);
    if (!mounted) return;
    if (err != null) {
      setState(() => _isSaved = !_isSaved); // revert
      messenger.showErrorSnackBar(err);
    }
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
    // Detail API does not include company_logo — fall back to recommendation's logo
    final logoUrl = j.companyLogoUrl ?? widget.job.companyLogoUrl;
    final isSaved = _isSaved;
    // Match data only comes from the recommendation endpoint
    final matchPercent = widget.job.matchPercent;
    final scoreBreakdown = widget.job.scoreBreakdown;
    final unreadNotifs = ref.watch(notificationUnreadProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppHeader(
        title: 'Job Detail',
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined,
                size: 22, color: AppColors.black87),
            onPressed: () {
              final job = _detailJob ?? widget.job;
              final slug = job.jobSlug ?? job.id;
              final url = 'https://nidusjob.com/jobs/$slug';
              Share.share(url, subject: '${job.title} at ${job.company}');
            },
          ),
          GestureDetector(
            onTap: () => context.push(NotificationsListView.routePath),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none_rounded,
                      size: 22, color: AppColors.black87),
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
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              isSaved ? Icons.bookmark : Icons.bookmark_border,
              size: 22,
              color: isSaved ? AppColors.primaryDark : AppColors.black87,
            ),
            onPressed: () => _onToggleSave(liveFromList.id),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert,
                size: 22, color: AppColors.black87),
            onSelected: (value) {
              if (value == 'report') _showReportSheet(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Report Job',
                        style: TextStyle(color: Colors.red)),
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
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (j.categoryName != null) ...[
                        _CategoryChip(category: j.categoryName!),
                        const SizedBox(height: 12),
                      ],
                      Text(j.title,
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                              color: AppColors.black87)),
                      const SizedBox(height: 16),
                      _buildCompanyRow(j, logoUrl),
                      const SizedBox(height: 16),
                      _buildMetaRow(j),
                      if (j.applicationDeadline != null) ...[
                        const SizedBox(height: 12),
                        _buildDeadlineRow(j),
                      ],
                      if (j.numberOfPositions != null) ...[
                        const SizedBox(height: 12),
                        _buildPositionsRow(j),
                      ],
                      if (_hasSalaryData(j)) ...[
                        const SizedBox(height: 12),
                        _buildSalaryApplicantRow(j),
                      ],
                      if (matchPercent != null) ...[
                        const SizedBox(height: 32),
                        _MatchInsightCard(
                          matchPercent: matchPercent,
                          scoreBreakdown: scoreBreakdown,
                        ),
                      ],
                      // Key Insights — lazy-loaded on first expand
                      const SizedBox(height: 24),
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
                      const SizedBox(height: 24),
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
                        const SizedBox(height: 32),
                        const Text('Required Skills',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        _buildSkillsSection(j.skills),
                      ],
                      if (j.educationFields.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const Text('Education Requirements',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: j.educationFields
                              .map((e) => _EduChip(field: e))
                              .toList(),
                        ),
                      ],
                      if (j.description.isNotEmpty ||
                          j.rawDescription != null) ...[
                        const SizedBox(height: 32),
                        const Text('Job Description',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        _HtmlDescriptionWidget(
                          rawHtml: j.rawDescription,
                          fallbackText: j.description,
                        ),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
          // Apply bar — full width, pinned under the content (was a floating
          // pill that covered cards).
          Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.grey200)),
            ),
            child: _ApplyButton(
              isApplied: j.isApplied,
              isAccepting: j.isAcceptingApplications,
              isExternal: j.isExternalApplication,
              isEmailApply: _hasText(j.externalApplicationEmail),
              loading: _applyCheckLoading || (_loadingDetail && j.isExternalApplication),
              onApply: () async {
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
                          child: Text(
                            'Continue',
                            style: TextStyle(color: AppColors.primaryDark),
                          ),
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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: AppColors.grey100, shape: BoxShape.circle),
            child: ClipOval(
              child: logoUrl != null
                  ? Image.network(logoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _logoFallback(j.company))
                  : _logoFallback(j.company),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(j.company,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5)),
                if (j.location.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(j.location,
                      style: TextStyle(
                          fontSize: 13,
                          color: AppColors.grey600,
                          height: 1.25)),
                ],
              ],
            ),
          ),
          if (canNavigate)
            const Icon(Icons.chevron_right, size: 18, color: AppColors.grey400),
        ],
      ),
    );
  }

  Widget _logoFallback(String company) => Center(
        child: Text(
            company.isNotEmpty ? company[0].toUpperCase() : '?',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark)),
      );

  Widget _buildMetaRow(JobModel j) {
    final parts = <String>[j.jobType];
    if (j.workType != null) parts.add(j.workType!);
    if (j.experienceLevel != null) parts.add(j.experienceLevel!);
    return Wrap(
      // Center the separator dots on the text line.
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: parts
          .expand((p) => [
                Text(p,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.grey600)),
                if (p != parts.last)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.circle,
                        size: 4, color: AppColors.grey400),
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
        ? ('Expired', Colors.red.shade700, Colors.red.shade50)
        : days == 0
            ? ('Last day', Colors.orange.shade800, Colors.orange.shade50)
            : ('${days}d left', Colors.orange.shade800, Colors.orange.shade50);
    return _InfoRow(
      icon: Icons.calendar_today_outlined,
      text: 'Deadline: $dateStr',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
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
          Text(j.salaryDisplay, style: AppTextStyles.subtitle),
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
          spacing: 8,
          runSpacing: 8,
          children: displayed.map((s) => _SkillChip(skill: s)).toList(),
        ),
        if (hasMore) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () =>
                setState(() => _skillsExpanded = !_skillsExpanded),
            child: Text(
              _skillsExpanded
                  ? 'See less'
                  : 'See ${skills.length - _skillsMax} more',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary),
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
        Icon(icon, size: 18, color: AppColors.grey500),
        const SizedBox(width: 10),
        Flexible(
          child: Text(text,
              style: TextStyle(fontSize: 14, color: AppColors.grey700)),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(category,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary)),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Text(field,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.grey700)),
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
  final VoidCallback onApply;

  const _ApplyButton({
    required this.isApplied,
    required this.isAccepting,
    required this.onApply,
    this.isExternal = false,
    this.isEmailApply = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final IconData icon;
    final String label;

    if (isApplied) {
      bg = const Color(0xFFD0D5DD);
      icon = Icons.check_rounded;
      label = 'Applied';
    } else if (!isAccepting) {
      bg = AppColors.grey400;
      icon = Icons.block_outlined;
      label = 'Closed';
    } else if (isExternal && isEmailApply) {
      bg = AppColors.primaryDark;
      icon = Icons.mail_outline_rounded;
      label = 'Apply via Email';
    } else if (isExternal) {
      bg = AppColors.primaryDark;
      icon = Icons.open_in_new_rounded;
      label = 'Apply Externally';
    } else {
      bg = AppColors.primaryDark;
      icon = Icons.arrow_forward_rounded;
      label = 'Apply Now';
    }

    final disabled = isApplied || !isAccepting || loading;

    return GestureDetector(
      onTap: disabled ? null : onApply,
      child: Container(
        width: double.infinity,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: loading
            ? const SizedBox(
                width: 72,
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isApplied
                              ? const Color(0xFF6B7280)
                              : Colors.white,
                          letterSpacing: 0.3)),
                  const SizedBox(width: 8),
                  Icon(icon,
                      color: isApplied ? const Color(0xFF6B7280) : Colors.white,
                      size: 20),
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
        ? 'Strong Match'
        : matchPercent >= 70
            ? 'Good Match'
            : 'Partial Match';

    final skillsPct = scoreBreakdown != null
        ? scoreBreakdown!['skills_score']!.round()
        : (matchPercent * 0.90).round();
    final educationPct = scoreBreakdown != null
        ? scoreBreakdown!['education_score']!.round()
        : (matchPercent * 1.05).clamp(0, 100).round();
    final experiencePct = scoreBreakdown != null
        ? scoreBreakdown!['experience_score']!.round()
        : (matchPercent * 0.95).round();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Match Insight',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 24),
          Row(
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: CustomPaint(
                  painter: _MatchScorePainter(score),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$matchPercent%',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600)),
                        Text(label,
                            style: TextStyle(
                                fontSize: 8,
                                color: AppColors.grey600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: [
                    _row('Skills Match', '$skillsPct%'),
                    const SizedBox(height: 12),
                    _row('Education Match', '$educationPct%'),
                    const SizedBox(height: 12),
                    _row('Experience Match', '$experiencePct%'),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style:
                    TextStyle(fontSize: 13, color: AppColors.grey600)),
          ),
          Text(value,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.black87)),
        ],
      );
}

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
          ..color = AppColors.grey200
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0);
    canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * percentage,
        false,
        Paint()
          ..color = AppColors.black87
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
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
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const Icon(Icons.bar_chart_rounded,
                      size: 20, color: AppColors.primaryDark),
                  const SizedBox(width: 8),
                  const Text('Key Insights',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
                  if (hasApplied) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Applied',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF16A34A))),
                    ),
                  ],
                  const Spacer(),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 22, color: AppColors.grey500),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen) ...[
            const Divider(height: 1, color: AppColors.grey200),
            Padding(
              padding: const EdgeInsets.all(20),
              child: isLoading
                  ? _buildSkeleton()
                  : isLocked
                      ? _buildLocked()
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
    return Column(
      children: List.generate(
        3,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.grey200,
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocked() {
    return Column(
      children: [
        const Icon(Icons.lock_outline_rounded, size: 28, color: AppColors.grey400),
        const SizedBox(height: 8),
        Text(
          'Key Insights are not included in your current plan.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.grey600),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: onUnlock,
            child: const Text('Unlock Now →',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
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
            const SizedBox(height: 20),
            const Divider(height: 1, color: AppColors.grey200),
            const SizedBox(height: 16),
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
        const _SectionLabel('Job Overview'),
        const SizedBox(height: 10),
        _InsightTile(
          icon: Icons.local_fire_department_outlined,
          label: 'Competition',
          trailing: _CompetitionBadge(level: ji.competitionLevel),
        ),
        _InsightTile(
          icon: Icons.trending_up_rounded,
          label: 'Applicants / Position',
          trailing: Text(
            ji.applicationsPerPosition.toStringAsFixed(1),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        if (ji.avgAtsScore > 0)
          _InsightTile(
            icon: Icons.gps_fixed_rounded,
            label: 'Avg ATS Score',
            trailing: Text(
              '${ji.avgAtsScore}%',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        if (ji.avgApplicantExperience > 0)
          _InsightTile(
            icon: Icons.school_outlined,
            label: 'Avg Experience',
            trailing: Text(
              '${ji.avgApplicantExperience.toStringAsFixed(1)} yrs',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        const SizedBox(height: 14),
        const _SectionLabel('Applicant Counts'),
        const SizedBox(height: 10),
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
        const _SectionLabel('Your Profile'),
        const SizedBox(height: 10),
        _InsightTile(
          icon: Icons.electric_bolt_rounded,
          label: 'Status',
          trailing: _StatusBadge(status: yi.applicationStatus),
        ),
        _InsightTile(
          icon: Icons.calendar_month_outlined,
          label: 'Applied On',
          trailing: Text(
            yi.appliedDate != null ? _fmtDate(yi.appliedDate!) : '—',
            style:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        _InsightTile(
          icon: Icons.schedule_rounded,
          label: 'Days Since Applied',
          trailing: Text(
            '${yi.daysSinceApplied} day${yi.daysSinceApplied == 1 ? '' : 's'}',
            style:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        _InsightTile(
          icon: Icons.visibility_outlined,
          label: 'Profile Viewed',
          trailing: yi.profileViewed
              ? const _SmallBadge('Yes', Color(0xFF16A34A), AppColors.successLight)
              : const _SmallBadge('Not yet', AppColors.grey600, AppColors.grey100),
        ),
        _InsightTile(
          icon: Icons.calendar_today_outlined,
          label: 'Viewed At',
          trailing: Text(
            yi.profileViewedAt != null ? _fmtDate(yi.profileViewedAt!) : '—',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: yi.profileViewedAt != null ? null : AppColors.grey400,
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (yi.yourAtsMatchScore > 0 || yi.avgAtsOfOthers > 0) ...[
          _ComparisonBars(
            title: 'ATS Score (%)',
            delta: yi.yourAtsVsAvg,
            deltaUnit: '% vs avg',
            rows: [
              if (yi.yourAtsMatchScore > 0)
                _BarData('You', yi.yourAtsMatchScore.toDouble(), 100.0, true),
              if (yi.avgAtsOfOthers > 0)
                _BarData('Others Avg', yi.avgAtsOfOthers.toDouble(), 100.0,
                    false),
            ],
          ),
          const SizedBox(height: 12),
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

  static String _fmtDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

// ── Key Insights helper widgets ───────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.grey700));
  }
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.grey400),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.grey600)),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status.toLowerCase()) {
      'shortlisted' => (AppColors.successLight, const Color(0xFF16A34A), 'Shortlisted'),
      'rejected' => (AppColors.errorSurface, AppColors.errorDark, 'Rejected'),
      'interview_scheduled' => (const Color(0xFFDBEAFE), const Color(0xFF2563EB), 'Interview Scheduled'),
      'hired' => (const Color(0xFFEDE9FE), const Color(0xFF7C3AED), 'Hired'),
      'under_review' => (const Color(0xFFDBEAFE), const Color(0xFF2563EB), 'Under Review'),
      'withdrawn' => (const Color(0xFFFFF7ED), const Color(0xFFD97706), 'Withdrawn'),
      _ => (AppColors.grey100, AppColors.grey600, 'Submitted'),
    };
    return _SmallBadge(label, fg, bg);
  }
}

class _SmallBadge extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  const _SmallBadge(this.label, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class _BarData {
  final String label;
  final double value;
  final double max;
  final bool isPrimary;
  const _BarData(this.label, this.value, this.max, this.isPrimary);
}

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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.grey700)),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: delta >= 0
                    ? AppColors.successLight
                    : AppColors.errorSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$sign$delta$deltaUnit',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: delta >= 0
                          ? const Color(0xFF16A34A)
                          : AppColors.errorDark)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...rows.map((r) {
          final fillRatio =
              (r.max > 0 ? r.value / r.max : 0.0).clamp(0.0, 1.0);
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 62,
                  child: Text(r.label,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.grey600)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: 14,
                      color: AppColors.grey100,
                      child: FractionallySizedBox(
                        widthFactor: fillRatio,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: BoxDecoration(
                            color: r.isPrimary
                                ? AppColors.primaryDark
                                : const Color(0xFF9CA3AF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 52,
                  child: Text(fmtVal(r.value),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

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
    final maxVal =
        bars.map((b) => b.$2).reduce(math.max).toDouble();
    final displayMax = maxVal < 1 ? 1.0 : maxVal;
    const chartH = 90.0;

    return SizedBox(
      height: chartH + 36,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: bars.map((b) {
          final ratio = b.$2 / displayMax;
          final barH =
              math.max(ratio * chartH, b.$2 > 0 ? 4.0 : 0.0);
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (b.$2 > 0)
                  Text('${b.$2}',
                      style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF374151))),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    height: barH,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark.withValues(alpha: 0.75),
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4)),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(b.$1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 9, color: AppColors.grey500)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CompetitionBadge extends StatelessWidget {
  final String level;
  const _CompetitionBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final String label;
    switch (level.toLowerCase()) {
      case 'high':
        bg = AppColors.errorSurface;
        fg = AppColors.errorDark;
        label = 'High';
      case 'low':
        bg = AppColors.successLight;
        fg = const Color(0xFF16A34A);
        label = 'Low';
      default:
        bg = const Color(0xFFFFF7ED);
        fg = const Color(0xFFD97706);
        label = 'Medium';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style:
              TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 20, color: AppColors.primaryDark),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('AI Match Analysis',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600)),
              ),
              if (analysis != null)
                _MatchLevelBadge(
                  score: analysis!.matchScore,
                  level: analysis!.matchLevel,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (isLoading)
            _buildLoading()
          else if (locked)
            _buildLocked()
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

  Widget _buildLocked() {
    return Column(
      children: [
        const Icon(Icons.lock_outline_rounded, size: 28, color: AppColors.grey400),
        const SizedBox(height: 8),
        Text(
          error ?? "You've used all your AI Match Analysis for this billing cycle.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.grey600),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: onUnlock,
            child: const Text('Unlock Now →',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildPrompt() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Get a detailed AI analysis of how your profile and resume match this role — including strengths, gaps, and recommendations.',
          style: TextStyle(fontSize: 13, color: AppColors.grey600, height: 1.5),
        ),
        const SizedBox(height: 8),
        Text(
          "Uses one Match Analysis from your plan's monthly allowance.",
          style: TextStyle(fontSize: 12, color: AppColors.grey500, fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: onAnalyze,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Analyze My Fit',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded,
                    color: Colors.white, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return const Column(
      children: [
        SizedBox(height: 12),
        CircularProgressIndicator(
            color: AppColors.primaryDark, strokeWidth: 2.5),
        SizedBox(height: 12),
        Text('Analyzing your profile...',
            style: TextStyle(fontSize: 13, color: AppColors.grey600)),
        SizedBox(height: 12),
      ],
    );
  }

  Widget _buildError() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(error!,
            style:
                const TextStyle(fontSize: 13, color: AppColors.error)),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onAnalyze,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Text('Retry',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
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
                painter:
                    _MatchScorePainter(a.matchScore / 100.0),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${a.matchScore}%',
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                _matchLevelLabel(a.matchLevel),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _matchLevelColor(a.matchLevel)),
              ),
            ),
          ],
        ),
        if (a.strengths.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Strengths',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: a.strengths
                .map((s) => _AnalysisChip(
                    text: s, color: const Color(0xFFDCFCE7),
                    textColor: const Color(0xFF15803D)))
                .toList(),
          ),
        ],
        if (a.missingSkills.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Missing Skills',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: a.missingSkills
                .map((s) => _AnalysisChip(
                    text: s, color: const Color(0xFFFEE2E2),
                    textColor: const Color(0xFFDC2626)))
                .toList(),
          ),
        ],
        if (a.weaknesses.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Areas to Improve',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          ...a.weaknesses.map(
            (w) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                          color: AppColors.grey400,
                          shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(w,
                        style: TextStyle(
                            fontSize: 13, color: AppColors.grey700)),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (a.recommendations.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Recommendations',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(a.recommendations,
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey700,
                  height: 1.5)),
        ],
      ],
    );
  }

  static String _matchLevelLabel(String level) =>
      switch (level.toUpperCase()) {
        'EXCELLENT' => 'Excellent Match',
        'GOOD' => 'Good Match',
        'PARTIAL' => 'Partial Match',
        'LOW' => 'Low Match',
        _ => level,
      };

  static Color _matchLevelColor(String level) =>
      switch (level.toUpperCase()) {
        'EXCELLENT' => const Color(0xFF16A34A),
        'GOOD' => AppColors.primaryDark,
        'PARTIAL' => const Color(0xFFD97706),
        'LOW' => AppColors.error,
        _ => AppColors.grey600,
      };
}

class _MatchLevelBadge extends StatelessWidget {
  final int score;
  final String level;
  const _MatchLevelBadge({required this.score, required this.level});

  @override
  Widget build(BuildContext context) {
    final color = _MatchAnalysisCard._matchLevelColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text('$score%',
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _AnalysisChip extends StatelessWidget {
  final String text;
  final Color color;
  final Color textColor;
  const _AnalysisChip(
      {required this.text,
      required this.color,
      required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: textColor)),
    );
  }
}

// ── Skill chip ────────────────────────────────────────────────────────────────

class _SkillChip extends StatelessWidget {
  final String skill;
  const _SkillChip({required this.skill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Text(skill,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryDark)),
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

  static const _bodyStyle = TextStyle(
    fontSize: 15,
    height: 1.7,
    color: Color(0xFF374151),
  );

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
        widgets.add(SizedBox(height: block is _HeadingBlock ? 20 : 10));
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
      return Text(block.text,
          style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.black87,
              height: 1.3));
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
                fontWeight: FontWeight.w700,
                color: AppColors.black87)));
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
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: _RichText(html: html, style: style)),
        ],
      ),
    );
  }
}
