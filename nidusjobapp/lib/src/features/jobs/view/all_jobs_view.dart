import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/all_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/jobs_filter_sheet.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/search/model/job_filter_options.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class AllJobsView extends ConsumerStatefulWidget {
  static const routePath = '/jobs/all';
  const AllJobsView({super.key});

  @override
  ConsumerState<AllJobsView> createState() => _AllJobsViewState();
}

class _AllJobsViewState extends ConsumerState<AllJobsView>
    with SearchDebounceMixin {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _stagger = FirstLoadStagger();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(allJobsProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(allJobsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    debounceSearch(value, ref.read(allJobsProvider.notifier).setSearch);
  }

  Future<void> _onToggleSave(String jobId) async {
    final err = await ref.read(allJobsProvider.notifier).toggleSave(jobId);
    if (!mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    final saved = ref
        .read(allJobsProvider)
        .items
        .where((j) => j.id == jobId)
        .firstOrNull
        ?.isSaved;
    if (saved == null) return;
    context.showSaveToast(
      thing: SavedThing.job,
      saved: saved,
      onUndo: () => _onToggleSave(jobId),
    );
  }

  Future<void> _openFilters() async {
    final next = await showJobsFilterSheet(
      context,
      current: ref.read(jobsFiltersProvider),
    );
    if (next == null || !mounted) return;
    _applyFilters(next);
  }

  void _applyFilters(SearchFilters filters) {
    _stagger.reset();
    ref.read(allJobsProvider.notifier).applyFilters(filters);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(allJobsProvider);
    final filters = ref.watch(jobsFiltersProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: SearchAppHeader(
        title: 'All Jobs',
        hintText: 'Search jobs, companies…',
        controller: _searchController,
        onChanged: (v) {
          _stagger.reset();
          _onSearchChanged(v);
        },
        onClear: () {
          _searchController.clear();
          _stagger.reset();
          ref.read(allJobsProvider.notifier).setSearch('');
        },
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Filters + work mode ───────────────────────────────
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
              child: Row(
                children: [
                  FilterPill(
                    label: 'Filters',
                    icon: Icons.tune_rounded,
                    count: filters.hasAny ? _filterCount(filters) : null,
                    selected: filters.hasAny,
                    onTap: _openFilters,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  for (final (value, label, icon) in const [
                    (null, 'All jobs', Icons.work_outline_rounded),
                    ('remote', 'Remote only', Icons.public_rounded),
                  ]) ...[
                    _FilterChip(
                      label: label,
                      icon: icon,
                      selected: state.filter == value,
                      onTap: () {
                        _stagger.reset();
                        ref.read(allJobsProvider.notifier).setFilter(value);
                      },
                    ),
                    const SizedBox(width: AppSpacing.s8),
                  ],
                ],
              ),
            ),
            // ── Active filters: "Dhaka x  Full time x  Clear all" ──
            if (filters.hasAny)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
                child: _ActiveFilters(
                  filters: filters,
                  onChanged: _applyFilters,
                ),
              ),
            // ── Result count ───────────────────────────────────────
            if (!state.isLoading && state.error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.search.isNotEmpty
                        ? '${state.items.length} result${state.items.length == 1 ? '' : 's'} for "${state.search}"'
                        : filters.hasAny
                            ? '${state.items.length}${state.hasMore ? '+' : ''} '
                                '${state.items.length == 1 && !state.hasMore ? 'job matches' : 'jobs match'} your filters'
                            : '${state.items.length}${state.hasMore ? '+' : ''} '
                                '${state.filter == 'remote' ? 'remote ' : ''}jobs available',
                    style: AppText.caption,
                  ),
                ),
              ),

            // ── List ───────────────────────────────────────────────
            Expanded(
              child: _buildBody(state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BackendPaginatedState<JobModel> state) {
    if (state.isLoading) return const JobListSkeleton();

    if (state.error != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => ref.read(allJobsProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty && ref.read(jobsFiltersProvider).hasAny) {
      return AppEmptyState(
        icon: Icons.filter_alt_off_outlined,
        title: 'No jobs match these filters',
        message: 'Try removing a filter or two.',
        actionLabel: 'Clear filters',
        onAction: () => _applyFilters(SearchFilters.empty),
      );
    }

    if (state.items.isEmpty) {
      final remoteOnly = state.filter == 'remote' && state.search.isEmpty;
      return AppEmptyState(
        icon: state.search.isNotEmpty
            ? Icons.search_off_rounded
            : Icons.work_outline_rounded,
        title: state.search.isNotEmpty
            ? 'No results for "${state.search}"'
            : state.filter == 'remote'
                ? 'No remote jobs open right now'
                : 'No jobs found',
        message: remoteOnly
            ? 'New roles are posted daily. Check back soon, or browse all jobs.'
            : 'Try a different search term.',
        actionLabel: remoteOnly ? 'Show all jobs' : null,
        onAction: () => ref.read(allJobsProvider.notifier).setFilter(null),
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () {
        _stagger.reset();
        return ref.read(allJobsProvider.notifier).refresh();
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
            AppSpacing.s16, 120 + MediaQuery.paddingOf(context).bottom),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == state.items.length) return const JobCardSkeleton();
          final job = state.items[i];
          return _stagger.wrap(
            ctx,
            job.id,
            i,
            JobCard(
              job: job,
              onTap: () => context.push(JobDetailView.routePath, extra: job),
              onSave: () => _onToggleSave(job.id),
            ),
          );
        },
      ),
    );
  }
}

/// Work-mode filter chip (design system: Chip / filter).
class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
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
              Icon(selected ? Icons.check_rounded : icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(label,
                  style: AppText.label.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

int _filterCount(SearchFilters f) =>
    f.activeCount + (f.locationQuery.trim().isEmpty ? 0 : 1);

/// Removable chips for the chosen filters, plus "Clear all" (web:
/// ActiveFilterChips).
class _ActiveFilters extends ConsumerWidget {
  final SearchFilters filters;
  final ValueChanged<SearchFilters> onChanged;

  const _ActiveFilters({required this.filters, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = filters;
    // Live category names once loaded (only asked for when one is chosen).
    final live = f.jobCategory.isEmpty
        ? null
        : ref.watch(jobCategoryOptionsProvider).value;
    final categories = live == null || live.isEmpty
        ? kCategoryOptions
        : {for (final c in live) c.name: c.slug};

    final chips = <(String, SearchFilters)>[
      if (f.locationQuery.trim().isNotEmpty)
        (f.locationQuery.trim(), f.copyWith(locationQuery: '')),
      if (f.jobCategory.isNotEmpty)
        (labelFor(categories, f.jobCategory), f.copyWith(jobCategory: '')),
      if (f.jobType.isNotEmpty)
        (labelFor(kJobTypeOptions, f.jobType), f.copyWith(jobType: '')),
      if (f.experienceLevel.isNotEmpty)
        (
          labelFor(kExperienceOptions, f.experienceLevel),
          f.copyWith(experienceLevel: ''),
        ),
      if (f.payRange.isNotEmpty)
        (
          'BDT ${labelFor(kPayRangeOptions, f.payRange)}',
          f.copyWith(payRange: ''),
        ),
      if (f.education.isNotEmpty)
        (labelFor(kEducationOptions, f.education), f.copyWith(education: '')),
    ];

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (label, without) in chips)
            _RemovableChip(label: label, onRemove: () => onChanged(without)),
          TextButton(
            onPressed: () => onChanged(SearchFilters.empty),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            ),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
  }
}

/// "Full time x": `brand50` pill, `brand950` text; tap anywhere removes it.
class _RemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _RemovableChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Remove filter $label',
      excludeSemantics: true,
      child: Material(
        color: AppColors.brand50,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.fullAll,
          side: BorderSide(color: AppColors.mint200),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRemove,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s12, 6, AppSpacing.s8, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: AppColors.brand950,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s4),
                const Icon(Icons.close_rounded,
                    size: 14, color: AppColors.brand950),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
