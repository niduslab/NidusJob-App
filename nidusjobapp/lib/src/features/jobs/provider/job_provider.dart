import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class RecommendedJobsNotifier extends AsyncNotifier<List<JobModel>> {
  late JobRepository _repo;

  @override
  Future<List<JobModel>> build() async {
    _repo = JobRepository(dio: ref.read(dioProvider));
    final result = await _repo.getRecommendedJobs();
    return result.fold((_) => [], (list) => list);
  }

  Future<void> toggleSave(String jobId) async {
    final list = state.asData?.value ?? [];
    state = AsyncData(
      list.map((j) {
        if (j.id == jobId) j.isSaved = !j.isSaved;
        return j;
      }).toList(),
    );
  }
}

final recommendedJobsProvider =
    AsyncNotifierProvider<RecommendedJobsNotifier, List<JobModel>>(
  RecommendedJobsNotifier.new,
);
