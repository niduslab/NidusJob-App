import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

class AllJobsNotifier extends BackendPaginatedNotifier<JobModel> {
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
    // filter = work mode ('remote' or null for all).
    final result =
        await _repo.getAllJobs(search: search, page: page, workMode: filter);
    return result.fold(
      (f) => throw f.message,
      (r) => (items: r.jobs, hasMore: r.hasMore),
    );
  }

  /// Optimistic save toggle. Returns an error message on failure, null on success.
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

final allJobsProvider = NotifierProvider<AllJobsNotifier,
    BackendPaginatedState<JobModel>>(AllJobsNotifier.new);
