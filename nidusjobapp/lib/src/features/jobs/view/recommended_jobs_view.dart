import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/match_tier.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class RecommendedJobsView extends ConsumerStatefulWidget {
  static const routePath = '/jobs/recommended';
  const RecommendedJobsView({super.key});

  @override
  ConsumerState<RecommendedJobsView> createState() =>
      _RecommendedJobsViewState();
}

class _RecommendedJobsViewState extends ConsumerState<RecommendedJobsView>
    with SearchDebounceMixin {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _stagger = FirstLoadStagger();

  // Match-level filter (null = all) and order, applied on-device like the
  // web (the top 100 matches come in one call).
  MatchTier? _tier;
  RecommendedSort _sort = RecommendedSort.match;

  List<JobModel> _visible(List<JobModel> items) {
    final list = _tier == null
        ? List.of(items)
        : items.where((j) => MatchTier.of(j.matchPercent) == _tier).toList();
    int byMatch(JobModel a, JobModel b) =>
        (b.matchPercent ?? 0).compareTo(a.matchPercent ?? 0);
    switch (_sort) {
      case RecommendedSort.match:
        list.sort(byMatch);
      case RecommendedSort.newest:
        list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
      case RecommendedSort.applicants:
        list.sort((a, b) {
          final c = (a.applicantCount ?? 0).compareTo(b.applicantCount ?? 0);
          return c != 0 ? c : byMatch(a, b);
        });
    }
    return list;
  }

  void _setTier(MatchTier? tier) {
    if (tier == _tier) return;
    _stagger.reset();
    setState(() => _tier = tier);
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
  }

  void _setSort(RecommendedSort sort) {
    if (sort == _sort) return;
    _stagger.reset();
    setState(() => _sort = sort);
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
  }

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(recommendedJobsProvider.notifier).refresh();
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
      ref.read(recommendedJobsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _stagger.reset();
    debounceSearch(value, ref.read(recommendedJobsProvider.notifier).setSearch);
  }

  Future<void> _onSave(String jobId) async {
    final err = await ref.read(recommendedJobsProvider.notifier).toggleSave(jobId);
    if (!mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    final saved = ref
        .read(recommendedJobsProvider)
        .items
        .where((j) => j.id == jobId)
        .firstOrNull
        ?.isSaved;
    if (saved == null) return;
    context.showSaveToast(
      thing: SavedThing.job,
      saved: saved,
      onUndo: () => _onSave(jobId),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BackendPaginatedState<JobModel>>(recommendedJobsProvider,
        (prev, next) {
      if (next.error != null &&
          next.error != prev?.error &&
          next.items.isNotEmpty) {
        context.showErrorSnackBar(next.error!);
      }
    });

    final state = ref.watch(recommendedJobsProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'Recommended jobs',
        hintText: 'Search recommendations…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          _stagger.reset();
          ref.read(recommendedJobsProvider.notifier).setSearch('');
        },
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (!state.isLoading &&
                state.error == null &&
                state.items.isNotEmpty)
              _FilterBar(
                summary: state.search.isEmpty
                    ? '${state.items.length}${state.hasMore ? '+' : ''} jobs matched for you'
                    : '${state.items.length} result${state.items.length == 1 ? '' : 's'} for "${state.search}"',
                items: state.items,
                tier: _tier,
                sort: _sort,
                onTier: _setTier,
                onSort: _setSort,
              ),
            Expanded(child: _buildBody(state)),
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
        onRetry: () => ref.read(recommendedJobsProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return AppEmptyState(
        icon: state.search.isEmpty
            ? Icons.work_outline_rounded
            : Icons.search_off_rounded,
        title: state.search.isEmpty
            ? 'No recommendations yet'
            : 'No results for "${state.search}"',
        message: state.search.isEmpty
            ? 'Complete your profile to get personalised job matches.'
            : 'Try a different search term.',
      );
    }

    final jobs = _visible(state.items);
    if (jobs.isEmpty) {
      final tier = _tier!;
      return AppEmptyState(
        icon: Icons.filter_alt_off_outlined,
        title: 'No ${tier.label.toLowerCase()} matches',
        message: 'None of your matches are ${tier.range} right now.',
        actionLabel: 'Show all matches',
        onAction: () => _setTier(null),
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () {
        _stagger.reset();
        return ref.read(recommendedJobsProvider.notifier).refresh();
      },
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
            AppSpacing.s16, AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
        itemCount: jobs.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == jobs.length) return const JobCardSkeleton();
          final job = jobs[i];
          return _stagger.wrap(
            ctx,
            job.id,
            i,
            JobCard(
              job: job,
              onTap: () => context.push(JobDetailView.routePath, extra: job),
              onSave: () => _onSave(job.id),
              showExternalBadge: false,
            ),
          );
        },
      ),
    );
  }
}

/// "24 jobs matched for you · Sort: Best match", then the match-level pills
/// (All / Excellent / Good / Partial / Low, each with its count).
class _FilterBar extends StatelessWidget {
  final String summary;
  final List<JobModel> items;
  final MatchTier? tier;
  final RecommendedSort sort;
  final ValueChanged<MatchTier?> onTier;
  final ValueChanged<RecommendedSort> onSort;

  const _FilterBar({
    required this.summary,
    required this.items,
    required this.tier,
    required this.sort,
    required this.onTier,
    required this.onSort,
  });

  @override
  Widget build(BuildContext context) {
    final counts = {for (final t in MatchTier.values) t: 0};
    for (final j in items) {
      final t = MatchTier.of(j.matchPercent);
      counts[t] = counts[t]! + 1;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, AppSpacing.s8, AppSpacing.s4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(summary,
                    style: AppText.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              PopupMenuButton<RecommendedSort>(
                tooltip: 'Sort jobs',
                initialValue: sort,
                onSelected: onSort,
                itemBuilder: (_) => [
                  for (final s in RecommendedSort.values)
                    CheckedPopupMenuItem(
                      value: s,
                      checked: s == sort,
                      child: Text(s.label),
                    ),
                ],
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.swap_vert_rounded,
                            size: 18, color: AppColors.brand700),
                        const SizedBox(width: AppSpacing.s4),
                        Text(sort.label,
                            style: AppText.label.copyWith(
                                color: AppColors.brand700,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            children: [
              FilterPill(
                label: 'All',
                count: items.length,
                selected: tier == null,
                onTap: () => onTier(null),
              ),
              for (final t in MatchTier.values)
                if (counts[t]! > 0 || tier == t) ...[
                  const SizedBox(width: AppSpacing.s8),
                  Semantics(
                    label: '${t.label} match, ${t.range}',
                    child: FilterPill(
                      label: t.label,
                      count: counts[t],
                      selected: tier == t,
                      onTap: () => onTier(t),
                    ),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}
