import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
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
            if (!state.isLoading && state.error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.search.isEmpty
                        ? '${state.items.length}${state.hasMore ? '+' : ''} jobs matched for you'
                        : '${state.items.length} result${state.items.length == 1 ? '' : 's'} for "${state.search}"',
                    style: AppText.caption,
                  ),
                ),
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
              onSave: () => _onSave(job.id),
              showExternalBadge: false,
            ),
          );
        },
      ),
    );
  }
}
