import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/repository/saved_jobs_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class SavedJobsNotifier extends AsyncNotifier<List<JobModel>> {
  late SavedJobsRepository _repo;

  @override
  Future<List<JobModel>> build() async {
    _repo = SavedJobsRepository(dio: ref.read(dioProvider));
    final result = await _repo.getSavedJobs();
    return result.fold((_) => [], (list) => list);
  }

  // Optimistically removes the job from the list when un-saved.
  Future<void> toggleSave(String jobId) async {
    final list = state.asData?.value ?? [];
    final result = await _repo.toggleSave(jobId);
    result.fold(
      (_) {},
      (isSaved) {
        if (!isSaved) {
          state = AsyncData(list.where((j) => j.id != jobId).toList());
        } else {
          state = AsyncData(list.map((j) {
            if (j.id == jobId) j.isSaved = true;
            return j;
          }).toList());
        }
      },
    );
  }
}

final savedJobsProvider =
    AsyncNotifierProvider<SavedJobsNotifier, List<JobModel>>(
  SavedJobsNotifier.new,
);
