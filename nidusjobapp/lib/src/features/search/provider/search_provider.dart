import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/search/repository/search_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

// ── Filter value model ────────────────────────────────────────────────────────

class SearchFilters {
  final String locationQuery;
  final String jobType;
  final String experienceLevel;
  final String education;
  final String jobCategory;
  final String payRange;

  const SearchFilters({
    this.locationQuery = '',
    this.jobType = '',
    this.experienceLevel = '',
    this.education = '',
    this.jobCategory = '',
    this.payRange = '',
  });

  int get activeCount {
    int n = 0;
    if (jobType.isNotEmpty) n++;
    if (experienceLevel.isNotEmpty) n++;
    if (education.isNotEmpty) n++;
    if (jobCategory.isNotEmpty) n++;
    if (payRange.isNotEmpty) n++;
    return n;
  }

  /// Any filter set, location included.
  bool get hasAny => activeCount > 0 || locationQuery.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is SearchFilters &&
      other.locationQuery == locationQuery &&
      other.jobType == jobType &&
      other.experienceLevel == experienceLevel &&
      other.education == education &&
      other.jobCategory == jobCategory &&
      other.payRange == payRange;

  @override
  int get hashCode => Object.hash(locationQuery, jobType, experienceLevel,
      education, jobCategory, payRange);

  SearchFilters copyWith({
    String? locationQuery,
    String? jobType,
    String? experienceLevel,
    String? education,
    String? jobCategory,
    String? payRange,
  }) =>
      SearchFilters(
        locationQuery: locationQuery ?? this.locationQuery,
        jobType: jobType ?? this.jobType,
        experienceLevel: experienceLevel ?? this.experienceLevel,
        education: education ?? this.education,
        jobCategory: jobCategory ?? this.jobCategory,
        payRange: payRange ?? this.payRange,
      );

  static const empty = SearchFilters();
}

// ── Search state ──────────────────────────────────────────────────────────────

class SearchState {
  final List<JobModel> results;
  final bool isSearching;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;
  final int totalResults;
  final String query;
  final SearchFilters filters;
  final bool hasSearched;
  final String? error;

  const SearchState({
    this.results = const [],
    this.isSearching = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.currentPage = 0,
    this.totalResults = 0,
    this.query = '',
    this.filters = SearchFilters.empty,
    this.hasSearched = false,
    this.error,
  });

  SearchState copyWith({
    List<JobModel>? results,
    bool? isSearching,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    int? totalResults,
    String? query,
    SearchFilters? filters,
    bool? hasSearched,
    String? error,
    bool clearError = false,
  }) =>
      SearchState(
        results: results ?? this.results,
        isSearching: isSearching ?? this.isSearching,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasMore: hasMore ?? this.hasMore,
        currentPage: currentPage ?? this.currentPage,
        totalResults: totalResults ?? this.totalResults,
        query: query ?? this.query,
        filters: filters ?? this.filters,
        hasSearched: hasSearched ?? this.hasSearched,
        error: clearError ? null : (error ?? this.error),
      );
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class SearchNotifier extends Notifier<SearchState> {
  late SearchRepository _repo;
  late JobRepository _jobRepo;

  @override
  SearchState build() {
    final dio = ref.read(dioProvider);
    _repo = SearchRepository(dio: dio);
    _jobRepo = JobRepository(dio: dio);
    return const SearchState();
  }

  Future<void> search({
    required String query,
    SearchFilters filters = SearchFilters.empty,
  }) async {
    state = SearchState(
      isSearching: true,
      query: query,
      filters: filters,
    );

    final result = await _repo.searchJobs(
      query: query,
      locationQuery: filters.locationQuery,
      jobType: filters.jobType,
      experienceLevel: filters.experienceLevel,
      education: filters.education,
      jobCategory: filters.jobCategory,
      payRange: filters.payRange,
      page: 1,
    );

    result.fold(
      (f) => state = state.copyWith(
        isSearching: false,
        error: f.message,
        hasSearched: true,
      ),
      (r) => state = state.copyWith(
        isSearching: false,
        results: r.jobs,
        hasMore: r.hasMore,
        currentPage: 1,
        totalResults: r.totalResults,
        hasSearched: true,
        clearError: true,
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isSearching) return;
    state = state.copyWith(isLoadingMore: true);

    final result = await _repo.searchJobs(
      query: state.query,
      locationQuery: state.filters.locationQuery,
      jobType: state.filters.jobType,
      experienceLevel: state.filters.experienceLevel,
      education: state.filters.education,
      jobCategory: state.filters.jobCategory,
      payRange: state.filters.payRange,
      page: state.currentPage + 1,
    );

    result.fold(
      (f) => state = state.copyWith(isLoadingMore: false, error: f.message),
      (r) => state = state.copyWith(
        isLoadingMore: false,
        results: [...state.results, ...r.jobs],
        hasMore: r.hasMore,
        currentPage: r.page,
        clearError: true,
      ),
    );
  }

  Future<String?> toggleSave(String jobId) async {
    // Optimistic update
    state = state.copyWith(
      results: state.results.map((j) {
        if (j.id == jobId) j.isSaved = !j.isSaved;
        return j;
      }).toList(),
    );

    // Persist to backend — revert flag on failure
    final result = await _jobRepo.toggleSaveJob(jobId);
    return result.fold(
      (f) {
        state = state.copyWith(
          results: state.results.map((j) {
            if (j.id == jobId) j.isSaved = !j.isSaved;
            return j;
          }).toList(),
        );
        return f.message;
      },
      (_) => null,
    );
  }
}

final searchProvider = NotifierProvider<SearchNotifier, SearchState>(SearchNotifier.new);
