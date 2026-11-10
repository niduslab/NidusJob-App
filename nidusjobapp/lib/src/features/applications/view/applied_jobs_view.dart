import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/interview_question_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/applications/view/application_detail_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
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
  final _stagger = FirstLoadStagger();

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
    _stagger.reset();
    debounceSearch(value, ref.read(applicationsProvider.notifier).setSearch);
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
            title: 'No boost credits',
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
        title: Row(
          children: [
            const AppIconTile(
              Icons.workspace_premium_rounded,
              color: AppColors.warningText,
              background: AppColors.warningSoft,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(child: Text(title)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(foregroundColor: AppColors.title),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push(PlansView.routePath);
            },
            child: const Text('Upgrade plan'),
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
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'Applied jobs',
        hintText: 'Search applications…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          _stagger.reset();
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
              onSelect: (f) {
                _stagger.reset();
                ref.read(applicationsProvider.notifier).setFilter(f);
              },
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
    if (state.isLoading) return const _AppListSkeleton();
    if (state.error != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => notifier.refresh(),
      );
    }
    if (totalAll == 0) {
      return AppEmptyState(
        icon: Icons.assignment_outlined,
        title: 'No applications yet',
        message: 'Jobs you apply to will appear here.',
        actionLabel: 'Browse jobs',
        onAction: () => context.go(AllJobsView.routePath),
      );
    }
    if (state.items.isEmpty) {
      final hasSearch = state.search.isNotEmpty;
      final hasFilter = state.filter != null && state.filter!.isNotEmpty;
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: hasSearch
            ? 'No results for "${state.search}"'
            : hasFilter
                ? 'No applications match this filter'
                : 'No matches',
        message: hasSearch
            ? 'Try a different search term.'
            : 'Try a different filter or clear it.',
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () {
        _stagger.reset();
        return notifier.refresh();
      },
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
            AppSpacing.s16, AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == state.items.length) return const _AppCardSkeleton();
          final item = state.items[i];
          final withdrawable =
              item.status == 'submitted' ||
              item.status == 'under_review' ||
              item.status == 'shortlisted' ||
              item.status == 'silver_candidate' ||
              item.status == 'interview_scheduled';
          return _stagger.wrap(
            ctx,
            item.id,
            i,
            _AppCard(
              app: item,
              // Application detail (status, ATS, answers, Live Tracker);
              // the job post is one tap away from there.
              onTap: () => context.push(
                ApplicationDetailView.pathFor(item.id),
                extra: item,
              ),
              onInterviewTap: () => _openInterviewInfo(item),
              onSmartGuideTap: () => _openSmartGuide(item),
              onBoostTap: () => _showBoostConfirm(item),
              isBoostLoading: _boostingId == item.id,
              onWithdrawTap:
                  withdrawable ? () => _showWithdrawConfirm(item) : null,
              isWithdrawLoading: _withdrawingId == item.id,
            ),
          );
        },
      ),
    );
  }
}

// ── Interview invitations link + filter chips ────────────────────────────────

/// Always-visible entry to the invitations list, with a pending count.
class _InterviewInvitationsLink extends ConsumerWidget {
  const _InterviewInvitationsLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingInvitationCountProvider);
    return AppCard(
      margin: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12, AppSpacing.s12, AppSpacing.s8, AppSpacing.s12),
      onTap: () => context.push(InterviewInvitationsView.routePath),
      child: Row(
        children: [
          const AppIconTile(Icons.event_available_rounded),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              'Interview invitations',
              style: AppText.label.copyWith(
                color: AppColors.title,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (pending > 0)
            AppStatusChip(label: '$pending new', tone: AppTone.warning),
          const SizedBox(width: AppSpacing.s4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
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
    ('under_review', 'In review', 'under_review'),
    ('shortlisted', 'Shortlisted', 'shortlisted'),
    ('interview_scheduled', 'Interview', 'interview_scheduled'),
    ('accepted', 'Accepted', 'accepted'),
    ('rejected', 'Rejected', 'rejected'),
    ('withdrawn', 'Withdrawn', 'withdrawn'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      child: Row(
        children: _tabs.map((tab) {
          final (value, label, countKey) = tab;
          final isActive = activeFilter == value ||
              (value == null && activeFilter == null);
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s8),
            child: FilterPill(
              label: label,
              count: counts[countKey] ?? 0,
              selected: isActive,
              onTap: () => onSelect(value),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Filter chip with a count (design system: Chip / filter). Unselected
/// `surface` + `border-strong`; selected `brand-50` + `brand-600` border +
/// `brand-950` text — the same pill as the Jobs tab.
class FilterPill extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill({
    super.key,
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.brand950 : AppColors.body;
    return Material(
      color: selected ? AppColors.brand50 : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.fullAll,
        side: BorderSide(
            color: selected ? AppColors.brand600 : AppColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppText.label.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: AppText.label.copyWith(
                    color: selected ? AppColors.brand950 : AppColors.muted,
                    fontWeight: FontWeight.w600,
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

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      // The withdraw text button carries its own 44px touch area.
      padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
          AppSpacing.s16, onWithdrawTap != null ? AppSpacing.s4 : AppSpacing.s16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: AppSpacing.s16),
          if (isTerminal)
            _TerminalStatusBar(status: app.status)
          else
            _ProgressStepper(step: step, status: app.status),
          const SizedBox(height: AppSpacing.s16),
          _StatusBox(
            message: _statusMessage(app.status),
            timeAgo: 'Applied ${app.appliedTimeAgo}',
          ),
          if (app.status == 'interview_scheduled') ...[
            const SizedBox(height: AppSpacing.s12),
            _InterviewCard(onTap: onInterviewTap),
          ],
          const SizedBox(height: AppSpacing.s12),
          _ActionRow(
            onSmartGuideTap: onSmartGuideTap,
            onBoostTap: onBoostTap,
            isBoostLoading: isBoostLoading,
            isBoosted: app.isBoosted,
            boostedUntil: app.boostedUntil,
          ),
          if (onWithdrawTap != null) ...[
            const SizedBox(height: AppSpacing.s4),
            Center(
              child: isWithdrawLoading
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.s12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.muted,
                        ),
                      ),
                    )
                  : TextButton(
                      onPressed: onWithdrawTap,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorText,
                        minimumSize: const Size(0, 44),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: AppText.label
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Withdraw application'),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final locationText = _locationLabel(app.location, app.jobType);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        JobCompanyLogo(url: app.companyLogoUrl, name: app.companyName),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.jobTitle,
                style: AppText.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${app.companyName}${locationText.isNotEmpty ? ' · $locationText' : ''}',
                style: AppText.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s8),
              ApplicationStatusChip(status: app.status),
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
          "Your application has been submitted. We'll keep you posted.",
        'under_review' =>
          'The team is reviewing your application. Good luck!',
        'shortlisted' || 'silver_candidate' =>
          "Great news — you've been shortlisted for this position.",
        'interview_scheduled' =>
          "You've been selected for an interview. Check your interview details below.",
        'accepted' => 'Congratulations! Your application has been accepted.',
        'rejected' =>
          'Thank you for applying. Unfortunately this role has been filled.',
        'withdrawn' => 'You have withdrawn your application.',
        _ => 'Your application status is being updated.',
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

/// Applied → In review → Interview. Done steps `brand600`, the current step
/// a `brand950` ring, upcoming `border-strong`. No glow.
class _ProgressStepper extends StatelessWidget {
  final int step; // 0=Applied, 1=In Review, 2=Interview
  final String status;

  const _ProgressStepper({required this.step, required this.status});

  String get _step1Label => switch (status) {
        'shortlisted' || 'silver_candidate' => 'Shortlisted',
        'under_review' => 'Under review',
        _ => 'In review',
      };

  @override
  Widget build(BuildContext context) {
    const dotDiameter = 12.0;
    const dotRadius = dotDiameter / 2;
    final labels = ['Applied', _step1Label, 'Interview'];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < 3; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: dotRadius - 1),
                child: Container(
                  height: 2,
                  color: i <= step ? AppColors.brand600 : AppColors.border,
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
                diameter: dotDiameter,
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                labels[i],
                style: AppText.caption.copyWith(
                  fontWeight: i == step ? FontWeight.w600 : FontWeight.w400,
                  color: i == step
                      ? AppColors.title
                      : i < step
                          ? AppColors.body
                          : AppColors.muted,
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
  final double diameter;

  const _StepDot({required this.status, this.diameter = 12});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (status) {
          _DotStatus.completed => AppColors.brand600,
          _DotStatus.active => AppColors.surface,
          _DotStatus.pending => AppColors.surface,
        },
        border: switch (status) {
          _DotStatus.completed => null,
          _DotStatus.active => Border.all(color: AppColors.brand950, width: 3),
          _DotStatus.pending =>
            Border.all(color: AppColors.borderStrong, width: 2),
        },
      ),
    );
  }
}

// ── Terminal status bar (rejected / accepted / withdrawn) ─────────────────────

class _TerminalStatusBar extends StatelessWidget {
  final String status;
  const _TerminalStatusBar({required this.status});

  @override
  Widget build(BuildContext context) {
    final tone = applicationStatusTone(status);
    final mark = switch (tone) {
      AppTone.success => AppColors.success,
      AppTone.error => AppColors.error,
      _ => AppColors.borderStrong,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 5),
            child: Divider(height: 2, thickness: 2),
          ),
        ),
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: mark, shape: BoxShape.circle),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              applicationStatusText(status),
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: tone.text,
              ),
            ),
          ],
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 5),
            child: Divider(height: 2, thickness: 2),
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
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Current status',
                  style: AppText.caption.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(timeAgo, style: AppText.caption),
            ],
          ),
          const SizedBox(height: 2),
          Text(message, style: AppText.label.copyWith(fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }
}

// ── Interview card ────────────────────────────────────────────────────────────

class _InterviewCard extends StatelessWidget {
  final VoidCallback onTap;
  const _InterviewCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.brand50,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.event_rounded,
                  size: 18, color: AppColors.brand950),
              const SizedBox(width: AppSpacing.s8),
              Text(
                'Upcoming interview',
                style: AppText.label.copyWith(
                  color: AppColors.brand950,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('See interview information'),
          ),
        ],
      ),
    );
  }
}

// ── Interview detail sheet ────────────────────────────────────────────────────

/// Sheet shell: `surface`, top corners `radius-lg`, a drag handle.
class _SheetShell extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SheetShell({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
        AppSpacing.s24, AppSpacing.s12, AppSpacing.s24, AppSpacing.s32),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      padding: padding,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: _Handle()),
            const SizedBox(height: AppSpacing.s16),
            child,
          ],
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 4,
        decoration: const BoxDecoration(
          color: AppColors.borderStrong,
          borderRadius: AppRadius.fullAll,
        ),
      );
}

class _InterviewDetailSheet extends StatelessWidget {
  final Map<String, dynamic> data;
  const _InterviewDetailSheet({required this.data});

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconTile(Icons.event_rounded),
              const SizedBox(width: AppSpacing.s12),
              Text('Interview details', style: AppText.title),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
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
    final words = label.replaceAll('_', ' ').trim();
    final displayLabel = words.isEmpty
        ? words
        : words[0].toUpperCase() + words.substring(1).toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(displayLabel, style: AppText.label.copyWith(color: AppColors.muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: AppText.label.copyWith(color: AppColors.title),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Skeletons ────────────────────────────────────────────────────────────────

/// Skeleton shaped like an application card.
class _AppCardSkeleton extends StatelessWidget {
  const _AppCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      margin: EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 48, height: 48),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 190, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 130, height: 12),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 90, height: 20),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(height: 12),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(height: 56, radius: AppRadius.mdAll),
        ],
      ),
    );
  }
}

class _AppListSkeleton extends StatelessWidget {
  const _AppListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      itemCount: 3,
      itemBuilder: (_, _) => const _AppCardSkeleton(),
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

  static final _compact = OutlinedButton.styleFrom(
    minimumSize: const Size(0, 40),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
    textStyle: AppText.label.copyWith(fontWeight: FontWeight.w600),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onSmartGuideTap,
            style: _compact,
            icon: const Icon(Icons.auto_awesome_rounded,
                size: 16, color: AppColors.brand600),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Smart guide', maxLines: 1),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: _currentlyBoosted
              // Boosted keeps its gold marker (the paid premium state).
              ? Container(
                  height: 40,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                  decoration: BoxDecoration(
                    color: AppColors.boostedGold4.withValues(alpha: 0.25),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.bolt_rounded,
                          size: 16, color: AppColors.boostedGold1),
                      const SizedBox(width: AppSpacing.s4),
                      Flexible(
                        child: Text(
                          _boostedUntilLabel(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(
                            color: AppColors.boostedText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : OutlinedButton.icon(
                  onPressed: isBoostLoading ? null : onBoostTap,
                  style: _compact,
                  icon: isBoostLoading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.muted),
                        )
                      : const Icon(Icons.bolt_rounded, size: 16),
                  label: const Text('Boost'),
                ),
        ),
      ],
    );
  }
}

// ── Boost confirmation sheet ──────────────────────────────────────────────────

class _BoostConfirmSheet extends StatelessWidget {
  final String jobTitle;
  final VoidCallback onConfirm;

  const _BoostConfirmSheet({required this.jobTitle, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      padding: EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s12,
          AppSpacing.s24, MediaQuery.of(context).viewInsets.bottom + AppSpacing.s24),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.boostedGold4.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.bolt_rounded,
                color: AppColors.boostedGold1, size: 28),
          ),
          const SizedBox(height: AppSpacing.s16),
          Text('Boost application', style: AppText.title),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Move your application to the top of the recruiter\'s list for "$jobTitle". This uses 1 boost credit.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.s24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm();
                  },
                  child: const Text('Yes, boost'),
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
    return _SheetShell(
      padding: EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s12,
          AppSpacing.s24, MediaQuery.of(context).viewInsets.bottom + AppSpacing.s24),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.errorSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.undo_rounded,
                color: AppColors.errorText, size: 26),
          ),
          const SizedBox(height: AppSpacing.s16),
          Text('Withdraw application', style: AppText.title),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Are you sure you want to withdraw your application for "$jobTitle"? This cannot be undone.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
          if (status == 'shortlisted' ||
              status == 'silver_candidate' ||
              status == 'interview_scheduled') ...[
            const SizedBox(height: AppSpacing.s12),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: const BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: AppRadius.mdAll,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 18, color: AppColors.warningText),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      status == 'interview_scheduled'
                          ? 'You have an upcoming interview scheduled. Withdrawing will cancel it.'
                          : 'You\'ve been shortlisted — the employer has expressed interest in you.',
                      style: AppText.label.copyWith(
                        color: AppColors.warningText,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Keep it'),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.surface,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm();
                  },
                  child: const Text('Yes, withdraw'),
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
      color: AppColors.surface,
      borderRadius:
          const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      child: CustomScrollView(
        controller: widget.scrollController,
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(child: _buildBody(context)),
          const SliverPadding(padding: EdgeInsets.only(bottom: AppSpacing.s32)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24, AppSpacing.s12, AppSpacing.s24, 0),
      child: Column(
        children: [
          const Center(child: _Handle()),
          const SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              const AppIconTile(Icons.auto_awesome_rounded),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart guide', style: AppText.title),
                    Text(
                      widget.jobTitle,
                      style: AppText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          const Divider(height: 1),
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

  Widget _circle(IconData icon, {Color bg = AppColors.brand50, Color fg = AppColors.brand950}) =>
      Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: fg, size: 32),
      );

  Widget _buildIdle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24, AppSpacing.s32, AppSpacing.s24, 0),
      child: Column(
        children: [
          _circle(Icons.psychology_rounded),
          const SizedBox(height: AppSpacing.s16),
          Text('AI interview preparation',
              style: AppText.title, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Get 10 interview questions tailored to this job and your profile. Uses 1 interview prep credit.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.s24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _generate,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Generate questions'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24, 48, AppSpacing.s24, 0),
      child: Column(
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
                color: AppColors.brand600, strokeWidth: 3),
          ),
          const SizedBox(height: AppSpacing.s24),
          Text(
            'AI is reading your resume\nand the job description…',
            textAlign: TextAlign.center,
            style: AppText.subtitle,
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'This usually takes 3–6 seconds.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final isCredits = _errorCode == 'INSUFFICIENT_CREDITS';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s24, AppSpacing.s32, AppSpacing.s24, 0),
      child: Column(
        children: [
          isCredits
              ? _circle(Icons.workspace_premium_rounded,
                  bg: AppColors.warningSoft, fg: AppColors.warningText)
              : _circle(Icons.error_outline_rounded,
                  bg: AppColors.errorSoft, fg: AppColors.errorText),
          const SizedBox(height: AppSpacing.s16),
          Text(
            isCredits ? 'No interview prep credits' : "Couldn't generate questions",
            style: AppText.title,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            _errorMessage ?? 'Something went wrong. Please try again.',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.s24),
          SizedBox(
            width: double.infinity,
            child: isCredits
                ? FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push(PlansView.routePath);
                    },
                    icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                    label: const Text('Upgrade plan'),
                  )
                : OutlinedButton(
                    onPressed: _generate,
                    child: const Text('Try again'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 18),
              const SizedBox(width: AppSpacing.s8),
              Text(
                '${_questions.length} questions ready',
                style: AppText.label.copyWith(
                  color: AppColors.successText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          ...List.generate(
            _questions.length,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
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
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(
          color: _expanded ? AppColors.borderStrong : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8, vertical: 2),
                    decoration: const BoxDecoration(
                      color: AppColors.sunken,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text(
                      'Q${widget.question.number}',
                      style: AppText.caption.copyWith(
                        color: AppColors.brand950,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      widget.question.question,
                      style: AppText.label.copyWith(
                        color: AppColors.title,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: AppMotion.base,
                    curve: AppMotion.enter,
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.muted),
                  ),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: AppSpacing.s12),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  'Suggested answer',
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(widget.question.answer, style: AppText.body),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
