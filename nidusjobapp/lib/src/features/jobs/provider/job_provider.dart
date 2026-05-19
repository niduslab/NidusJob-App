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

  /// Submits an application. Returns null on success, error message on failure.
  /// Marks isApplied = true in the list on success.
  Future<String?> applyToJob({
    required String jobId,
    int? resumeId,
    String? coverLetter,
  }) async {
    final result = await _repo.applyForJob(
      jobId: jobId,
      resumeId: resumeId,
      coverLetter: coverLetter,
    );
    return result.fold(
      (f) => f.message,
      (_) {
        replaceItems(state.items.map((j) {
          if (j.id == jobId) j.isApplied = true;
          return j;
        }).toList());
        return null;
      },
    );
  }

  /// Optimistic toggle. Reverts on failure.
  Future<void> toggleSave(String jobId) async {
    final flipped = state.items.map((j) {
      if (j.id == jobId) j.isSaved = !j.isSaved;
      return j;
    }).toList();
    replaceItems(flipped);
    final result = await _repo.toggleSaveJob(jobId);
    result.fold(
      (_) {
        final reverted = state.items.map((j) {
          if (j.id == jobId) j.isSaved = !j.isSaved;
          return j;
        }).toList();
        replaceItems(reverted);
      },
      (_) {},
    );
  }
}

final recommendedJobsProvider = NotifierProvider<RecommendedJobsNotifier,
    BackendPaginatedState<JobModel>>(RecommendedJobsNotifier.new);
