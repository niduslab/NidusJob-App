import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/search/repository/search_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

/// Filters chosen on the Jobs tab (location, category, job type…).
class JobsFiltersNotifier extends Notifier<SearchFilters> {
  @override
  SearchFilters build() => SearchFilters.empty;

  void set(SearchFilters filters) => state = filters;
}

final jobsFiltersProvider =
    NotifierProvider<JobsFiltersNotifier, SearchFilters>(
      JobsFiltersNotifier.new,
    );

/// The Jobs tab list. Without filters it pages `GET /jobs/posts/` (fast);
/// with any filter it uses the same search as the web Jobs page
/// (`POST /ai/search/jobs/`, an empty keyword is fine).
class AllJobsNotifier extends BackendPaginatedNotifier<JobModel> {
  late JobRepository _repo;
  late SearchRepository _search;

  @override
  void init() {
    _repo = JobRepository(dio: ref.read(dioProvider));
    _search = SearchRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<({List<JobModel> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final filters = ref.read(jobsFiltersProvider);
    if (filters.hasAny) {
      // The search API has no work-mode field: "Remote only" goes into the
      // keyword, which the AI search understands.
      final query = [
        if (search != null && search.isNotEmpty) search,
        if (filter == 'remote') 'remote',
      ].join(' ');
      final result = await _search.searchJobs(
        query: query,
        locationQuery: filters.locationQuery.trim(),
        jobType: filters.jobType,
        experienceLevel: filters.experienceLevel,
        education: filters.education,
        jobCategory: filters.jobCategory,
        payRange: filters.payRange,
        page: page,
      );
      return result.fold(
        (f) => throw f.message,
        (r) => (items: r.jobs, hasMore: r.hasMore),
      );
    }
    // filter = work mode ('remote' or null for all).
    final result = await _repo.getAllJobs(
      search: search,
      page: page,
      workMode: filter,
    );
    return result.fold(
      (f) => throw f.message,
      (r) => (items: r.jobs, hasMore: r.hasMore),
    );
  }

  /// Applies new filters and reloads from page 1 (keeps keyword and
  /// "Remote only").
  Future<void> applyFilters(SearchFilters filters) async {
    if (filters == ref.read(jobsFiltersProvider)) return;
    ref.read(jobsFiltersProvider.notifier).set(filters);
    await setFilter(state.filter);
  }

  /// Optimistic save toggle. Returns an error message on failure, null on success.
  Future<String?> toggleSave(String jobId) async {
    final flipped = state.items.map((j) {
      if (j.id == jobId) j.isSaved = !j.isSaved;
      return j;
    }).toList();
    replaceItems(flipped);
    final result = await _repo.toggleSaveJob(jobId);
    return result.fold((f) {
      final reverted = state.items.map((j) {
        if (j.id == jobId) j.isSaved = !j.isSaved;
        return j;
      }).toList();
      replaceItems(reverted);
      return f.message;
    }, (_) => null);
  }
}

final allJobsProvider =
    NotifierProvider<AllJobsNotifier, BackendPaginatedState<JobModel>>(
      AllJobsNotifier.new,
    );
