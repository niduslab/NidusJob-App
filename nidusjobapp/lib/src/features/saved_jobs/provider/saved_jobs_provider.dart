import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/repository/saved_jobs_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

class SavedJobsNotifier extends PaginatedListNotifier<JobModel> {
  late SavedJobsRepository _repo;

  @override
  void init() {
    _repo = SavedJobsRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<List<JobModel>> fetchItems() async {
    final result = await _repo.getSavedJobs();
    return result.fold((f) => throw f.message, (list) => list);
  }

  @override
  bool matchesSearch(JobModel job, String query) {
    final q = query.toLowerCase();
    return job.title.toLowerCase().contains(q) ||
        job.company.toLowerCase().contains(q) ||
        job.location.toLowerCase().contains(q);
  }

  Future<String?> toggleSave(String jobId) async {
    final wasInList = state.allItems.any((j) => j.id == jobId);
    if (wasInList) {
      replaceAll(state.allItems.where((j) => j.id != jobId).toList());
    }
    final result = await _repo.toggleSave(jobId);
    return result.fold(
      (f) {
        refresh();
        return f.message;
      },
      (isSaved) {
        if (isSaved && !wasInList) refresh();
        return null;
      },
    );
  }
}

final savedJobsProvider =
    NotifierProvider<SavedJobsNotifier, PaginatedListState<JobModel>>(
  SavedJobsNotifier.new,
);
