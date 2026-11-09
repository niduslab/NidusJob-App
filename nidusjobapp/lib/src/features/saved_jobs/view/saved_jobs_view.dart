import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/provider/saved_jobs_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: SearchAppHeader(
        title: 'Saved Jobs',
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
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.error != null && state.allItems.isEmpty) {
      return _ErrorState(onRetry: notifier.refresh, message: state.error!);
    }
    if (state.allItems.isEmpty) {
      return const _EmptyState();
    }
    if (filtered.isEmpty) {
      return _NoResultsState(query: state.search);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: notifier.refresh,
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        itemCount: jobs.length + (hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == jobs.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2),
              ),
            );
          }
          return _SavedJobCard(
            job: jobs[i],
            onTap: () =>
                context.push(JobDetailView.routePath, extra: jobs[i]),
            onToggleSave: () { _onToggleSave(jobs[i].id); },
          );
        },
      ),
    );
  }
}

// ── Job card ──────────────────────────────────────────────────────────────────

class _SavedJobCard extends StatelessWidget {
  final JobModel job;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const _SavedJobCard({
    required this.job,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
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
            _CompanyLogo(url: job.companyLogoUrl, name: job.company),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.company.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    job.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A1F24),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _meta,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.grey500,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (job.isExternalApplication) ...[
                    const SizedBox(height: 6),
                    const ExternalJobChip(),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (job.badgeText != null) ...[
                  _Badge(text: job.badgeText!),
                  const SizedBox(height: 8),
                ],
                GestureDetector(
                  onTap: onToggleSave,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: job.isSaved
                          ? AppColors.background
                          : AppColors.grey100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      job.isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: job.isSaved
                          ? AppColors.primaryDark
                          : AppColors.grey500,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _meta {
    final parts = <String>[];
    if (job.location.isNotEmpty) parts.add(job.location);
    if (job.workType != null) parts.add(job.workType!);
    parts.add(job.jobType);
    return parts.join(' · ');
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

class _Badge extends StatelessWidget {
  final String text;
  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    final isBoosted = text == 'Boosted';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isBoosted ? null : const Color(0xFFF3F4F6),
        gradient: isBoosted
            ? const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AppColors.boostedGold1,
                  AppColors.boostedGold2,
                  AppColors.boostedGold3,
                  AppColors.boostedGold4,
                ],
              )
            : null,
        border:
            isBoosted ? Border.all(color: AppColors.boostedGold3) : null,
        boxShadow: isBoosted
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isBoosted ? AppColors.boostedText : AppColors.grey600,
        ),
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
          Icon(Icons.bookmark_border_rounded,
              size: 72, color: AppColors.grey200),
          const SizedBox(height: 16),
          Text(
            'No saved jobs yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.grey400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bookmark jobs you like to find them here',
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
  const _NoResultsState({required this.query});

  @override
  Widget build(BuildContext context) {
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
              query.isEmpty ? 'No matches' : 'No results for "$query"',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different search term.',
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
