import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/provider/saved_jobs_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class SavedJobsView extends ConsumerStatefulWidget {
  const SavedJobsView({super.key});

  static const routePath = '/jobs/saved';

  @override
  ConsumerState<SavedJobsView> createState() => _SavedJobsViewState();
}

class _SavedJobsViewState extends ConsumerState<SavedJobsView>
    with SearchDebounceMixin {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(savedJobsProvider.notifier).refresh();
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
      ref.read(savedJobsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    debounceSearch(value, ref.read(savedJobsProvider.notifier).setSearch);
  }

  Future<void> _onToggleSave(String jobId) async {
    final wasSaved =
        ref.read(savedJobsProvider).allItems.any((j) => j.id == jobId);
    final err = await ref.read(savedJobsProvider.notifier).toggleSave(jobId);
    if (!mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    context.showSaveToast(
      thing: SavedThing.job,
      saved: !wasSaved,
      showView: false, // already on Saved Jobs
      onUndo: () => _onToggleSave(jobId),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PaginatedListState<JobModel>>(savedJobsProvider, (prev, next) {
      if (next.error != null &&
          next.error != prev?.error &&
          next.allItems.isNotEmpty) {
        context.showErrorSnackBar(next.error!);
      }
    });

    final state = ref.watch(savedJobsProvider);
    final notifier = ref.read(savedJobsProvider.notifier);
    final jobs = notifier.displayedItems();
    final filtered = notifier.filteredItems();
    final hasMore = notifier.hasMore;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'Saved jobs',
        hintText: 'Search saved jobs…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          ref.read(savedJobsProvider.notifier).setSearch('');
        },
      ),
      body: _buildBody(state, notifier, jobs, filtered, hasMore),
    );
  }

  Widget _buildBody(
    PaginatedListState<JobModel> state,
    SavedJobsNotifier notifier,
    List<JobModel> jobs,
    List<JobModel> filtered,
    bool hasMore,
  ) {
    if (state.isLoading) return const JobListSkeleton();
    if (state.error != null && state.allItems.isEmpty) {
      return AppErrorState(message: state.error!, onRetry: notifier.refresh);
    }
    if (state.allItems.isEmpty) {
      return AppEmptyState(
        icon: Icons.bookmark_border_rounded,
        title: 'No saved jobs yet',
        message: 'Tap the bookmark on any job to keep it here.',
        actionLabel: 'Browse jobs',
        onAction: () => context.go(AllJobsView.routePath),
      );
    }
    if (filtered.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: state.search.isEmpty
            ? 'No matches'
            : 'No results for "${state.search}"',
        message: 'Try a different search term.',
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: notifier.refresh,
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
            AppSpacing.s16, AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
        itemCount: jobs.length + (hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == jobs.length) return const JobCardSkeleton();
          final job = jobs[i];
          return JobCard(
            job: job,
            onTap: () => context.push(JobDetailView.routePath, extra: job),
            onSave: () => _onToggleSave(job.id),
          );
        },
      ),
    );
  }
}
