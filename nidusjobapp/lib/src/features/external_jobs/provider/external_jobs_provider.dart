import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/model/external_job_model.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/repository/external_jobs_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

class ExternalJobsNotifier
    extends BackendPaginatedNotifier<ExternalJobModel> {
  late ExternalJobsRepository _repo;

  @override
  void init() {
    _repo = ExternalJobsRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<({List<ExternalJobModel> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final result = await _repo.getExternalJobs(search: search, page: page);
    return result.fold(
      (f) => throw f.message,
      (r) => (items: r.jobs, hasMore: r.hasMore),
    );
  }

  Future<String?> addJob({
    required String jobTitle,
    required String originalJobUrl,
    required String companyName,
    String? jobDescription,
  }) async {
    final result = await _repo.createExternalJob(
      jobTitle: jobTitle,
      originalJobUrl: originalJobUrl,
      companyName: companyName,
      jobDescription: jobDescription,
    );
    return result.fold(
      (f) => f.message,
      (job) {
        state = state.copyWith(items: [job, ...state.items]);
        return null;
      },
    );
  }

  Future<String?> removeJob(String id) async {
    final optimistic = state.items.where((j) => j.id != id).toList();
    replaceItems(optimistic);
    final result = await _repo.deleteExternalJob(id);
    return result.fold(
      (f) {
        refresh();
        return f.message;
      },
      (_) => null,
    );
  }
}

final externalJobsProvider = NotifierProvider<ExternalJobsNotifier,
    BackendPaginatedState<ExternalJobModel>>(ExternalJobsNotifier.new);
