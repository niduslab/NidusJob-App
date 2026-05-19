import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/shimmer_utils.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class AppliedJobsView extends ConsumerStatefulWidget {
  const AppliedJobsView({super.key});

  static const routePath = '/jobs/applied';

  @override
  ConsumerState<AppliedJobsView> createState() => _AppliedJobsViewState();
}

class _AppliedJobsViewState extends ConsumerState<AppliedJobsView> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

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
    _debounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(applicationsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(applicationsProvider.notifier).setSearch(value.trim());
    });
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
          // Show tabs if data is loaded and user has applications,
          // or show shimmer while loading to avoid showing 0 counts.
          if (state.isLoading && state.items.isEmpty && totalAll == 0)
            const _LoadingFilterTabs()
          else if (totalAll > 0)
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
          return _AppCard(
            app: state.items[i],
            onTap: () => _openDetail(state.items[i]),
          );
        },
      ),
    );
  }
}

// ── Filter tabs ──────────────────────────────────────────────────────────────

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

  const _AppCard({required this.app, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(app.status);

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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _CompanyLogo(url: app.companyLogoUrl, name: app.companyName),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.companyName.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    app.jobTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A1F24),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _StatusChip(label: app.statusLabel, color: statusColor),
                      const SizedBox(width: 8),
                      Text(
                        app.appliedTimeAgo,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.grey500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.grey400, size: 24),
          ],
        ),
      ),
    );
  }

  static Color _statusColor(String status) => switch (status) {
        'submitted' => const Color(0xFF4CAF50),
        'under_review' => const Color(0xFFFF9800),
        'shortlisted' || 'silver_candidate' => const Color(0xFF2196F3),
        'accepted' => const Color(0xFF43A047),
        'rejected' => const Color(0xFFF44336),
        'withdrawn' => const Color(0xFF9E9E9E),
        _ => Colors.grey,
      };
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey.shade700,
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

class _LoadingFilterTabs extends StatelessWidget {
  const _LoadingFilterTabs();

  @override
  Widget build(BuildContext context) {
    return ShimmerUtils.buildShimmer(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(
              4,
              (i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  width: 80,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
