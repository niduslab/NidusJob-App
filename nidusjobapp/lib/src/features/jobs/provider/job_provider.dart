import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

class RecommendedJobsNotifier extends BackendPaginatedNotifier<JobModel> {
  late JobRepository _repo;

  @override
  void init() {
    _repo = JobRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<({List<JobModel> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final result = await _repo.getRecommendedJobs(search: search, page: page);
    return result.fold(
      (f) => throw f.message,
      (r) => (items: r.jobs, hasMore: r.hasMore),
    );
  }

  void markApplied(String jobId) {
    final updated = state.items.map((j) {
      if (j.id == jobId) j.isApplied = true;
      return j;
    }).toList();
    replaceItems(updated);
  }

  void removeJob(String jobId) {
    replaceItems(state.items.where((j) => j.id != jobId).toList());
  }

  /// Optimistic toggle. Reverts on failure. Returns error message or null.
  Future<String?> toggleSave(String jobId) async {
    final flipped = state.items.map((j) {
      if (j.id == jobId) j.isSaved = !j.isSaved;
      return j;
    }).toList();
    replaceItems(flipped);
    final result = await _repo.toggleSaveJob(jobId);
    return result.fold(
      (f) {
        final reverted = state.items.map((j) {
          if (j.id == jobId) j.isSaved = !j.isSaved;
          return j;
        }).toList();
        replaceItems(reverted);
        return f.message;
      },
      (_) => null,
    );
  }
}

final recommendedJobsProvider = NotifierProvider<RecommendedJobsNotifier,
    BackendPaginatedState<JobModel>>(RecommendedJobsNotifier.new);
