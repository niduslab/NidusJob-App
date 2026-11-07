import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/interview_question_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class AppliedJobsView extends ConsumerStatefulWidget {
  const AppliedJobsView({super.key});

  static const routePath = '/jobs/applied';

  @override
  ConsumerState<AppliedJobsView> createState() => _AppliedJobsViewState();
}

class _AppliedJobsViewState extends ConsumerState<AppliedJobsView>
    with SearchDebounceMixin {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  // ID of the application currently being boosted (shows spinner on its card)
  String? _boostingId;
  // ID of the application currently being withdrawn
  String? _withdrawingId;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(applicationsProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(applicationsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    debounceSearch(value, ref.read(applicationsProvider.notifier).setSearch);
  }

  Future<void> _openDetail(ApplicationModel app) async {
    final slug = app.jobSlug;
    if (slug == null || slug.isEmpty) return;
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.getJobDetail(slug);
    if (!mounted) return;
    result.fold(
      (_) {},
      (job) => context.push(JobDetailView.routePath, extra: job),
    );
  }

  Future<void> _openInterviewInfo(ApplicationModel app) async {
    final interviewId = app.interviewId;
    if (interviewId == null) {
      context.showErrorSnackBar(
        'Interview details are not yet available. Check back soon.',
      );
      return;
    }
    final repo = ApplicationsRepository(dio: ref.read(dioProvider));
    final result = await repo.getInterviewDetail(interviewId);
    if (!mounted) return;
    result.fold(
      (failure) => context.showErrorSnackBar(failure.message),
      (data) => _showInterviewSheet(data),
    );
  }

  void _showInterviewSheet(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InterviewDetailSheet(data: data),
    );
  }

  void _openSmartGuide(ApplicationModel app) {
    final jobId = int.tryParse(app.jobId ?? '');
    if (jobId == null) {
      context.showErrorSnackBar('Job information unavailable. Please try again.');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => _SmartGuideSheet(
          jobId: jobId,
          jobTitle: app.jobTitle,
          scrollController: scrollCtrl,
        ),
      ),
    );
  }

  void _showBoostConfirm(ApplicationModel app) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BoostConfirmSheet(
        jobTitle: app.jobTitle,
        onConfirm: () => _doBoost(app),
      ),
    );
  }

  void _showWithdrawConfirm(ApplicationModel app) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WithdrawConfirmSheet(
        jobTitle: app.jobTitle,
        status: app.status,
        onConfirm: () => _doWithdraw(app),
      ),
    );
  }

  Future<void> _doWithdraw(ApplicationModel app) async {
    setState(() => _withdrawingId = app.id);
    final repo = ApplicationsRepository(dio: ref.read(dioProvider));
    final result = await repo.withdrawApplication(app.id);
    if (!mounted) return;
    setState(() => _withdrawingId = null);
    result.fold(
      (failure) => context.showErrorSnackBar(failure.message),
      (_) {
        context.showSuccessSnackBar('Application withdrawn successfully.');
        ref.read(applicationsProvider.notifier).refresh();
      },
    );
  }

  Future<void> _doBoost(ApplicationModel app) async {
    setState(() => _boostingId = app.id);
    final repo = ApplicationsRepository(dio: ref.read(dioProvider));
    final result = await repo.boostApplication(app.id);
    if (!mounted) return;
    setState(() => _boostingId = null);
    result.fold(
      (failure) {
        if (failure.code == 'INSUFFICIENT_CREDITS') {
          _showCreditsDialog(
            title: 'No Boost Credits',
            message: failure.message,
          );
        } else {
          context.showErrorSnackBar(failure.message);
        }
      },
      (message) {
        context.showSuccessSnackBar(message);
        ref.read(applicationsProvider.notifier).refresh();
      },
    );
  }

  void _showCreditsDialog({required String title, required String message}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.boostedGold4.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.workspace_premium_rounded,
                  color: AppColors.boostedGold1, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content: Text(message,
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not Now'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark),
            onPressed: () {
              Navigator.pop(ctx);
              context.push(PlansView.routePath);
            },
            child: const Text('Upgrade Plan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(applicationsProvider);
    final notifier = ref.read(applicationsProvider.notifier);
    final counts = notifier.statusCounts();
    final totalAll = counts['all'] ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: SearchAppHeader(
        title: 'Applied Jobs',
        hintText: 'Search applications…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          ref.read(applicationsProvider.notifier).setSearch('');
        },
      ),
      body: Column(
        children: [
          const _InterviewInvitationsLink(),
          // Filter tabs only useful if the user has any applications at all.
          if (totalAll > 0)
            _FilterTabs(
              activeFilter: state.filter,
              counts: counts,
              onSelect: (f) =>
                  ref.read(applicationsProvider.notifier).setFilter(f),
            ),
          Expanded(child: _buildBody(state, notifier, totalAll)),
        ],
      ),
    );
  }

  Widget _buildBody(
    BackendPaginatedState<ApplicationModel> state,
    ApplicationsNotifier notifier,
    int totalAll,
  ) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return _ErrorState(
        onRetry: () => notifier.refresh(),
        message: state.error!,
      );
    }
    if (totalAll == 0) {
      return const _EmptyState();
    }
    if (state.items.isEmpty) {
      return _NoResultsState(
        query: state.search,
        filter: state.filter,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => notifier.refresh(),
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == state.items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2),
              ),
            );
          }
          final item = state.items[i];
          final withdrawable =
              item.status == 'submitted' ||
              item.status == 'under_review' ||
              item.status == 'shortlisted' ||
              item.status == 'silver_candidate' ||
              item.status == 'interview_scheduled';
          return _AppCard(
            app: item,
            onTap: () => _openDetail(item),
            onInterviewTap: () => _openInterviewInfo(item),
            onSmartGuideTap: () => _openSmartGuide(item),
            onBoostTap: () => _showBoostConfirm(item),
            isBoostLoading: _boostingId == item.id,
            onWithdrawTap: withdrawable ? () => _showWithdrawConfirm(item) : null,
            isWithdrawLoading: _withdrawingId == item.id,
          );
        },
      ),
    );
  }
}

// ── Filter tabs ──────────────────────────────────────────────────────────────

/// Always-visible entry to the invitations list, with a pending count.
class _InterviewInvitationsLink extends ConsumerWidget {
  const _InterviewInvitationsLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingInvitationCountProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(InterviewInvitationsView.routePath),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.event_available_rounded,
                    size: 20, color: AppColors.primaryDark),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Interview Invitations',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black87,
                    ),
                  ),
                ),
                if (pending > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$pending new',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                Icon(Icons.chevron_right_rounded, color: AppColors.grey400),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final String? activeFilter;
  final Map<String, int> counts;
  final ValueChanged<String?> onSelect;

  const _FilterTabs({
    required this.activeFilter,
    required this.counts,
    required this.onSelect,
  });

  static const _tabs = <(String?, String, String)>[
    // (filter value sent to backend, label, count key)
    (null, 'All', 'all'),
    ('submitted', 'Submitted', 'submitted'),
    ('under_review', 'In Review', 'under_review'),
    ('shortlisted', 'Shortlisted', 'shortlisted'),
    ('interview_scheduled', 'Interview', 'interview_scheduled'),
    ('accepted', 'Accepted', 'accepted'),
    ('rejected', 'Rejected', 'rejected'),
    ('withdrawn', 'Withdrawn', 'withdrawn'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: _tabs.map((tab) {
            final (value, label, countKey) = tab;
            final isActive = activeFilter == value ||
                (value == null && activeFilter == null);
            final count = counts[countKey] ?? 0;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _Tab(
                label: label,
                count: count,
                isActive: isActive,
                onTap: () => onSelect(value),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final int count;
  final bool isActive;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.count,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : const Color(0xFFF4F6F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.grey200,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AppColors.black87,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.25)
                    : Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isActive ? Colors.white : AppColors.grey600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Application card ──────────────────────────────────────────────────────────

class _AppCard extends StatelessWidget {
  final ApplicationModel app;
  final VoidCallback onTap;
  final VoidCallback onInterviewTap;
  final VoidCallback onSmartGuideTap;
  final VoidCallback onBoostTap;
  final bool isBoostLoading;
  final VoidCallback? onWithdrawTap;
  final bool isWithdrawLoading;

  const _AppCard({
    required this.app,
    required this.onTap,
    required this.onInterviewTap,
    required this.onSmartGuideTap,
    required this.onBoostTap,
    this.isBoostLoading = false,
    this.onWithdrawTap,
    this.isWithdrawLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final step = _stepIndex(app.status);
    final isTerminal = app.status == 'rejected' ||
        app.status == 'accepted' ||
        app.status == 'withdrawn';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey200, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            if (isTerminal)
              _TerminalStatusBar(status: app.status)
            else
              _ProgressStepper(step: step, status: app.status),
            const SizedBox(height: 14),
            _StatusBox(
              message: _statusMessage(app.status),
              timeAgo: 'Applied ${app.appliedTimeAgo}',
            ),
            if (app.status == 'interview_scheduled') ...[
              const SizedBox(height: 12),
              _InterviewCard(onTap: onInterviewTap),
            ],
            const SizedBox(height: 12),
            _ActionRow(
              onSmartGuideTap: onSmartGuideTap,
              onBoostTap: onBoostTap,
              isBoostLoading: isBoostLoading,
              isBoosted: app.isBoosted,
              boostedUntil: app.boostedUntil,
            ),
            if (onWithdrawTap != null) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: isWithdrawLoading ? null : onWithdrawTap,
                child: Center(
                  child: isWithdrawLoading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.grey400,
                          ),
                        )
                      : Text(
                          'Withdraw Application',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.grey500,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.grey400,
                          ),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final locationText = _locationLabel(app.location, app.jobType);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _CompanyLogo(url: app.companyLogoUrl, name: app.companyName),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.jobTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                '${app.companyName}${locationText.isNotEmpty ? ' • $locationText' : ''}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static int _stepIndex(String status) => switch (status) {
        'submitted' => 0,
        'under_review' || 'shortlisted' || 'silver_candidate' => 1,
        'interview_scheduled' || 'accepted' => 2,
        'rejected' || 'withdrawn' => 1,
        _ => 0,
      };

  static String _statusMessage(String status) => switch (status) {
        'submitted' =>
          "Your application has been submitted. We'll keep you posted!",
        'under_review' =>
          "The team is reviewing your application. Good luck!",
        'shortlisted' || 'silver_candidate' =>
          "Great news! You've been shortlisted for this position.",
        'interview_scheduled' =>
          "You've been selected for an interview! Check your interview details below.",
        'accepted' => "Congratulations! Your application has been accepted.",
        'rejected' =>
          "Thank you for applying. Unfortunately this role has been filled.",
        'withdrawn' => "You have withdrawn your application.",
        _ => "Your application status is being updated.",
      };

  static String _locationLabel(String location, String jobType) {
    final type = jobType.toLowerCase();
    if (type.contains('remote')) return 'Remote';
    if (type.contains('hybrid')) return 'Hybrid';
    if (type.contains('on_site') || type.contains('onsite')) return 'On-site';
    if (location.isNotEmpty) return location;
    return '';
  }
}

// ── Progress stepper ─────────────────────────────────────────────────────────

enum _DotStatus { completed, active, pending }

class _ProgressStepper extends StatelessWidget {
  final int step; // 0=Applied, 1=In Review, 2=Interview
  final String status;

  const _ProgressStepper({required this.step, required this.status});

  String get _step1Label => switch (status) {
        'shortlisted' || 'silver_candidate' => 'Shortlisted',
        'under_review' => 'Under Review',
        _ => 'In Review',
      };

  // 0=none, 1=soft glow (under_review), 2=strong glow (shortlisted)
  int get _glowLevel => switch (status) {
        'shortlisted' || 'silver_candidate' => 2,
        'under_review' => 1,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    const activeColor = AppColors.primary;
    const dotDiameter = 10.0;
    const dotRadius = dotDiameter / 2;
    final labels = ['Applied', _step1Label, 'Interview'];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < 3; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: dotRadius),
                child: Container(
                  height: 2,
                  color: i <= step ? activeColor : AppColors.grey300,
                ),
              ),
            ),
          Column(
            children: [
              _StepDot(
                status: i < step
                    ? _DotStatus.completed
                    : i == step
                        ? _DotStatus.active
                        : _DotStatus.pending,
                activeColor: activeColor,
                diameter: dotDiameter,
                glowLevel: i == step ? _glowLevel : 0,
              ),
              const SizedBox(height: 5),
              Text(
                labels[i],
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight:
                      i == step ? FontWeight.w600 : FontWeight.w400,
                  color: i <= step ? activeColor : AppColors.grey400,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  final _DotStatus status;
  final Color activeColor;
  final double diameter;
  // 0=none, 1=soft glow, 2=strong glow
  final int glowLevel;

  const _StepDot({
    required this.status,
    required this.activeColor,
    this.diameter = 10,
    this.glowLevel = 0,
  });

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      _DotStatus.completed => Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(color: activeColor, shape: BoxShape.circle),
        ),
      _DotStatus.active => Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: activeColor, width: 2.5),
            boxShadow: glowLevel > 0
                ? [
                    BoxShadow(
                      color: activeColor.withValues(
                          alpha: glowLevel == 2 ? 0.55 : 0.3),
                      blurRadius: glowLevel == 2 ? 10 : 6,
                      spreadRadius: glowLevel == 2 ? 3.0 : 1.5,
                    ),
                  ]
                : null,
          ),
        ),
      _DotStatus.pending => Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            color: AppColors.grey300,
            shape: BoxShape.circle,
          ),
        ),
    };
  }
}

// ── Terminal status bar (rejected / accepted / withdrawn) ─────────────────────

class _TerminalStatusBar extends StatelessWidget {
  final String status;
  const _TerminalStatusBar({required this.status});

  bool get _isAccepted => status == 'accepted';

  Color get _color => _isAccepted ? AppColors.primary : AppColors.grey400;

  String get _label => switch (status) {
        'accepted' => 'Accepted',
        'withdrawn' => 'Withdrawn',
        _ => 'Rejected',
      };

  @override
  Widget build(BuildContext context) {
    final lineColor =
        _isAccepted ? AppColors.primary.withValues(alpha: 0.35) : AppColors.grey300;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(height: 2, color: lineColor),
          ),
        ),
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _color,
                shape: BoxShape.circle,
                boxShadow: _isAccepted
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.45),
                          blurRadius: 10,
                          spreadRadius: 3,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _color,
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(height: 2, color: lineColor),
          ),
        ),
      ],
    );
  }
}

// ── Status box ────────────────────────────────────────────────────────────────

class _StatusBox extends StatelessWidget {
  final String message;
  final String timeAgo;

  const _StatusBox({required this.message, required this.timeAgo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                'Current Status',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                timeAgo,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.grey500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            message,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.black54,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? url;
  final String name;

  const _CompanyLogo({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url != null
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(),
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
      );
}

// ── Interview card ────────────────────────────────────────────────────────────

class _InterviewCard extends StatelessWidget {
  final VoidCallback onTap;
  const _InterviewCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 7),
              Text(
                'Upcoming Interview',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'See Interview Information',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Interview detail sheet ────────────────────────────────────────────────────

class _InterviewDetailSheet extends StatelessWidget {
  final Map<String, dynamic> data;
  const _InterviewDetailSheet({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 20, color: AppColors.primaryDark),
              const SizedBox(width: 10),
              Text(
                'Interview Details',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...data.entries
              .where((e) => e.value != null)
              .map((e) => _DetailRow(label: e.key, value: '${e.value}')),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final displayLabel = label
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty
            ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
            : w)
        .join(' ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              displayLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: AppColors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

// ── State widgets ────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_outlined,
              size: 72, color: AppColors.grey200),
          const SizedBox(height: 16),
          Text(
            'No applications yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.grey400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Jobs you apply to will appear here',
            style: TextStyle(fontSize: 14, color: AppColors.grey400),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _NoResultsState extends StatelessWidget {
  final String query;
  final String? filter;
  const _NoResultsState({required this.query, required this.filter});

  @override
  Widget build(BuildContext context) {
    final hasSearch = query.isNotEmpty;
    final hasFilter = filter != null && filter!.isNotEmpty;
    final msg = hasSearch
        ? 'No results for "$query"'
        : hasFilter
            ? 'No applications match this filter'
            : 'No matches';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 56, color: AppColors.grey300),
            const SizedBox(height: 16),
            Text(
              msg,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? 'Try a different search term.'
                  : 'Try a different filter or clear it.',
              style: TextStyle(fontSize: 13, color: AppColors.grey400),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.grey300),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.grey500),
            ),
            const SizedBox(height: 20),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

// ── Action row (Smart Guide + Boost) ─────────────────────────────────────────

class _ActionRow extends StatelessWidget {
  final VoidCallback onSmartGuideTap;
  final VoidCallback onBoostTap;
  final bool isBoostLoading;
  final bool isBoosted;
  final DateTime? boostedUntil;

  const _ActionRow({
    required this.onSmartGuideTap,
    required this.onBoostTap,
    required this.isBoostLoading,
    required this.isBoosted,
    this.boostedUntil,
  });

  bool get _currentlyBoosted =>
      isBoosted &&
      (boostedUntil == null || boostedUntil!.isAfter(DateTime.now()));

  String _boostedUntilLabel() {
    if (boostedUntil == null) return 'Boosted';
    final d = boostedUntil!;
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return 'Until ${d.day} ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Smart Guide button — AI ring highlights the AI feature
        Expanded(
          child: _AiRingButton(onTap: onSmartGuideTap),
        ),
        const SizedBox(width: 8),
        // Boost button
        Expanded(
          child: GestureDetector(
            onTap: _currentlyBoosted || isBoostLoading ? null : onBoostTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: _currentlyBoosted
                    ? AppColors.boostedGold4.withValues(alpha: 0.15)
                    : AppColors.grey100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _currentlyBoosted
                      ? AppColors.boostedGold3.withValues(alpha: 0.5)
                      : AppColors.grey300,
                ),
              ),
              child: isBoostLoading
                  ? const SizedBox(
                      height: 16,
                      child: Center(
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.boostedGold1),
                        ),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 14,
                          color: _currentlyBoosted
                              ? AppColors.boostedGold1
                              : AppColors.grey500,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _currentlyBoosted
                              ? _boostedUntilLabel()
                              : 'Boost',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _currentlyBoosted
                                ? AppColors.boostedGold1
                                : AppColors.grey500,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── AI ring button (Smart Guide) ─────────────────────────────────────────────

class _AiRingButton extends StatefulWidget {
  final VoidCallback onTap;
  const _AiRingButton({required this.onTap});

  @override
  State<_AiRingButton> createState() => _AiRingButtonState();
}

class _AiRingButtonState extends State<_AiRingButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) => CustomPaint(
          painter: _AiRingPainter(progress: _ctrl.value),
          child: child,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_awesome_rounded,
                  size: 14, color: AppColors.primary),
              const SizedBox(width: 5),
              Text(
                'Smart Guide',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiRingPainter extends CustomPainter {
  final double progress;
  const _AiRingPainter({required this.progress});

  static const _colors = [
    Color(0xFF00D4FF), // cyan
    Color(0xFF7B2FFF), // purple
    Color(0xFF25D97C), // green — matches app accent
    Color(0xFF00D4FF), // wrap back to cyan
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.0;
    const cornerRadius = 8.0;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        colors: _colors,
        startAngle: 0,
        endAngle: 2 * math.pi,
        transform: GradientRotation(2 * math.pi * progress),
      ).createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(cornerRadius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_AiRingPainter old) => old.progress != progress;
}

// ── Boost confirmation sheet ──────────────────────────────────────────────────

class _BoostConfirmSheet extends StatelessWidget {
  final String jobTitle;
  final VoidCallback onConfirm;

  const _BoostConfirmSheet({required this.jobTitle, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 24),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.boostedGold4.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.bolt_rounded,
                color: AppColors.boostedGold1, size: 30),
          ),
          const SizedBox(height: 16),
          const Text(
            'Boost Application',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Push your application to the top of the recruiter\'s list for "$jobTitle". This will use 1 boost credit.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textMuted, height: 1.5),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.grey300),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel',
                      style: TextStyle(color: AppColors.grey600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: AppColors.boostedGold1,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm();
                  },
                  child: const Text('Yes, Boost',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Withdraw confirmation sheet ───────────────────────────────────────────────

class _WithdrawConfirmSheet extends StatelessWidget {
  final String jobTitle;
  final String status;
  final VoidCallback onConfirm;

  const _WithdrawConfirmSheet({
    required this.jobTitle,
    required this.status,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 24),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.undo_rounded, color: Colors.red, size: 28),
          ),
          const SizedBox(height: 16),
          const Text(
            'Withdraw Application',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Are you sure you want to withdraw your application for "$jobTitle"? This cannot be undone.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textMuted, height: 1.5),
          ),
          if (status == 'shortlisted' ||
              status == 'silver_candidate' ||
              status == 'interview_scheduled') ...[
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: Colors.orange.withValues(alpha: 0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 15, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status == 'interview_scheduled'
                          ? 'You have an upcoming interview scheduled. Withdrawing will cancel it.'
                          : 'You\'ve been shortlisted — the employer has expressed interest in you.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.orange,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.grey300),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Keep It',
                      style: TextStyle(color: AppColors.grey600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.red.shade600,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm();
                  },
                  child: const Text('Yes, Withdraw',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Smart Guide sheet ─────────────────────────────────────────────────────────

enum _GuideState { idle, loading, error, done }

class _SmartGuideSheet extends ConsumerStatefulWidget {
  final int jobId;
  final String jobTitle;
  final ScrollController scrollController;

  const _SmartGuideSheet({
    required this.jobId,
    required this.jobTitle,
    required this.scrollController,
  });

  @override
  ConsumerState<_SmartGuideSheet> createState() => _SmartGuideSheetState();
}

class _SmartGuideSheetState extends ConsumerState<_SmartGuideSheet> {
  _GuideState _state = _GuideState.idle;
  List<InterviewQuestion> _questions = [];
  String? _errorMessage;
  String? _errorCode;

  Future<void> _generate() async {
    setState(() {
      _state = _GuideState.loading;
      _errorMessage = null;
      _errorCode = null;
    });
    final repo = ApplicationsRepository(dio: ref.read(dioProvider));
    final result = await repo.generateInterviewQuestions(widget.jobId);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _state = _GuideState.error;
        _errorMessage = failure.message;
        _errorCode = failure.code;
      }),
      (data) => setState(() {
        _state = _GuideState.done;
        _questions = data.questions;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: CustomScrollView(
        controller: widget.scrollController,
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(child: _buildBody(context)),
          const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Smart Guide',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark),
                    ),
                    Text(
                      widget.jobTitle,
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.grey200),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (_state) {
      _GuideState.idle => _buildIdle(),
      _GuideState.loading => _buildLoading(),
      _GuideState.error => _buildError(context),
      _GuideState.done => _buildQuestions(),
    };
  }

  Widget _buildIdle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.psychology_rounded,
                color: AppColors.primary, size: 40),
          ),
          const SizedBox(height: 20),
          const Text(
            'AI Interview Preparation',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Generate 10 tailored interview questions based on this job description and your profile. Uses 1 interview prep credit.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13.5, color: AppColors.textMuted, height: 1.5),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _generate,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Generate Questions',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(24, 48, 24, 0),
      child: Column(
        children: [
          CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3),
          SizedBox(height: 24),
          Text(
            'AI is analyzing your resume\nand the job description…',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
                height: 1.5),
          ),
          SizedBox(height: 10),
          Text(
            'This usually takes 3–6 seconds.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final isCredits = _errorCode == 'INSUFFICIENT_CREDITS';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: isCredits
                  ? AppColors.boostedGold4.withValues(alpha: 0.15)
                  : AppColors.errorSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredits
                  ? Icons.workspace_premium_rounded
                  : Icons.error_outline_rounded,
              color: isCredits ? AppColors.boostedGold1 : AppColors.error,
              size: 36,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            isCredits ? 'No Interview Prep Credits' : 'Generation Failed',
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? 'Something went wrong. Please try again.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textMuted, height: 1.5),
          ),
          const SizedBox(height: 24),
          if (isCredits)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  context.push(PlansView.routePath);
                },
                icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                label: const Text('Upgrade Plan',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _generate,
                child: const Text('Try Again',
                    style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuestions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.primary, size: 16),
              const SizedBox(width: 6),
              Text(
                '${_questions.length} questions ready',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(
            _questions.length,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _QuestionCard(
                question: _questions[i],
                initiallyExpanded: i == 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Question accordion card ───────────────────────────────────────────────────

class _QuestionCard extends StatefulWidget {
  final InterviewQuestion question;
  final bool initiallyExpanded;

  const _QuestionCard({
    required this.question,
    this.initiallyExpanded = false,
  });

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: _expanded
              ? AppColors.primary.withValues(alpha: 0.04)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _expanded ? AppColors.primary.withValues(alpha: 0.25) : AppColors.grey200,
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Q${widget.question.number}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.question.question,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.textMuted),
                  ),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.grey200),
                const SizedBox(height: 12),
                const Text(
                  'Suggested Answer:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.question.answer,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.black87,
                    height: 1.55,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
