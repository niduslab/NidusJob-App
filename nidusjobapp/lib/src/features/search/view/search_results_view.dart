import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_sheet.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class SearchResultsView extends ConsumerStatefulWidget {
  const SearchResultsView({super.key});

  static const routePath = '/search/results';

  @override
  ConsumerState<SearchResultsView> createState() => _SearchResultsViewState();
}

class _SearchResultsViewState extends ConsumerState<SearchResultsView> {
  final _scrollCtrl = ScrollController();
  final _stagger = FirstLoadStagger();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(searchProvider.notifier).loadMore();
    }
  }

  Future<void> _onSave(String jobId) async {
    final err = await ref.read(searchProvider.notifier).toggleSave(jobId);
    if (!mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    final saved = ref
        .read(searchProvider)
        .results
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
    ref.listen<SearchState>(searchProvider, (prev, next) {
      if (next.error != null &&
          next.error != prev?.error &&
          next.results.isNotEmpty) {
        context.showErrorSnackBar(next.error!);
      }
      // A new search animates its first results in again.
      if (next.isSearching && !(prev?.isSearching ?? false)) _stagger.reset();
    });

    final state = ref.watch(searchProvider);
    final unreadNotifs = ref.watch(notificationUnreadProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.title),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: Material(
          color: AppColors.sunken,
          borderRadius: AppRadius.mdAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => SearchSheet.show(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      color: AppColors.muted, size: 20),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      state.query.isEmpty ? 'Search jobs…' : state.query,
                      style: state.query.isEmpty
                          ? AppText.body.copyWith(color: AppColors.subtle)
                          : AppText.body.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (state.filters.activeCount > 0)
                    Container(
                      margin: const EdgeInsets.only(left: AppSpacing.s8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s8, vertical: 2),
                      decoration: const BoxDecoration(
                        color: AppColors.brand950,
                        borderRadius: AppRadius.fullAll,
                      ),
                      child: Text(
                        '${state.filters.activeCount}',
                        style: AppText.micro.copyWith(color: AppColors.surface),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filters',
            icon: const Icon(Icons.tune_rounded,
                color: AppColors.title, size: 22),
            onPressed: () => SearchSheet.show(context),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(NotificationsListView.routePath),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded,
                    color: AppColors.title, size: 22),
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
                        border:
                            Border.all(color: AppColors.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(SearchState state) {
    if (state.isSearching) return const JobListSkeleton();

    if (!state.hasSearched) {
      return AppEmptyState(
        icon: Icons.search_rounded,
        title: 'Search for jobs',
        message: 'Type a title, skill, or company name.',
        actionLabel: 'Start a search',
        onAction: () => SearchSheet.show(context),
      );
    }

    if (state.error != null && state.results.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => ref.read(searchProvider.notifier).search(
              query: state.query,
              filters: state.filters,
            ),
      );
    }

    if (state.results.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No results for "${state.query}"',
        message: 'Try a different keyword or remove some filters.',
        actionLabel: 'Change search',
        onAction: () => SearchSheet.show(context),
      );
    }

    final filters = state.filters.activeCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Result count ──
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${state.totalResults} result${state.totalResults == 1 ? '' : 's'} for "${state.query}"',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
              ),
              if (filters > 0)
                Text(
                  '$filters filter${filters == 1 ? '' : 's'}',
                  style: AppText.caption.copyWith(
                      color: AppColors.brand700, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
                AppSpacing.s16, 100 + MediaQuery.paddingOf(context).bottom),
            itemCount: state.results.length + (state.isLoadingMore ? 1 : 0),
            itemBuilder: (ctx, i) {
              if (i == state.results.length) return const JobCardSkeleton();
              final job = state.results[i];
              return _stagger.wrap(
                ctx,
                job.id,
                i,
                JobCard(
                  job: job,
                  onTap: () =>
                      context.push(JobDetailView.routePath, extra: job),
                  onSave: () => _onSave(job.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
