import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/model/external_job_model.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/repository/external_jobs_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class ExternalJobsNotifier
    extends AsyncNotifier<List<ExternalJobModel>> {
  late ExternalJobsRepository _repo;

  @override
  Future<List<ExternalJobModel>> build() async {
    _repo = ExternalJobsRepository(dio: ref.read(dioProvider));
    final result = await _repo.getExternalJobs();
    return result.fold((_) => [], (list) => list);
  }
}

final externalJobsProvider =
    AsyncNotifierProvider<ExternalJobsNotifier, List<ExternalJobModel>>(
  ExternalJobsNotifier.new,
);
