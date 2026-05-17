import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class ApplicationsNotifier
    extends AsyncNotifier<ApplicationsPage> {
  late ApplicationsRepository _repo;

  @override
  Future<ApplicationsPage> build() async {
    _repo = ApplicationsRepository(dio: ref.read(dioProvider));
    final result = await _repo.getMyApplications();
    return result.fold(
      (_) => const ApplicationsPage(
          applications: [], meta: ApplicationsMeta.empty),
      (page) => page,
    );
  }
}

final applicationsProvider =
    AsyncNotifierProvider<ApplicationsNotifier, ApplicationsPage>(
  ApplicationsNotifier.new,
);
