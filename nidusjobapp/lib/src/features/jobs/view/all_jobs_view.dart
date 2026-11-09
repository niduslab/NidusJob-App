import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/all_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(allJobsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      extendBody: true,
      appBar: SearchAppHeader(
        title: 'All Jobs',
        hintText: 'Search jobs, companies…',
        controller: _searchController,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchController.clear();
          ref.read(allJobsProvider.notifier).setSearch('');
        },
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Work-mode filter ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  for (final (value, label, icon) in const [
                    (null, 'All jobs', Icons.work_outline_rounded),
                    ('remote', 'Remote only', Icons.public_rounded),
                  ]) ...[
                    ChoiceChip(
                      avatar: Icon(
                        icon,
                        size: 16,
                        color: state.filter == value
                            ? Colors.white
                            : AppColors.grey600,
                      ),
                      label: Text(label),
                      selected: state.filter == value,
                      onSelected: (_) => ref
                          .read(allJobsProvider.notifier)
                          .setFilter(value),
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: state.filter == value
                            ? Colors.white
                            : AppColors.grey600,
                      ),
                      selectedColor: AppColors.primaryDark,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: state.filter == value
                            ? AppColors.primaryDark
                            : AppColors.grey200,
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            // ── Result count strip ─────────────────────────────────
            if (!state.isLoading && state.error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.search.isEmpty
                        ? '${state.items.length}${state.hasMore ? '+' : ''} '
                            '${state.filter == 'remote' ? 'remote ' : ''}jobs available'
                        : '${state.items.length} result${state.items.length == 1 ? '' : 's'} for "${state.search}"',
                    style: TextStyle(fontSize: 12, color: AppColors.grey500),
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
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.grey300),
              const SizedBox(height: 16),
              Text(
                state.error!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.grey500),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => ref.read(allJobsProvider.notifier).refresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, size: 56, color: AppColors.grey300),
              const SizedBox(height: 16),
              Text(
                state.search.isNotEmpty
                    ? 'No results for "${state.search}"'
                    : state.filter == 'remote'
                        ? 'No remote jobs open right now'
                        : 'No jobs found',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                state.filter == 'remote' && state.search.isEmpty
                    ? 'New roles are posted daily — check back soon, or '
                        'browse all jobs.'
                    : 'Try a different search term.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.grey400),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.read(allJobsProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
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
          final job = state.items[i];
          return JobCard(
            job: job,
            onTap: () => context.push(JobDetailView.routePath, extra: job),
            onSave: () => _onToggleSave(job.id),
            showFollow: false,
          );
        },
      ),
    );
  }
}
