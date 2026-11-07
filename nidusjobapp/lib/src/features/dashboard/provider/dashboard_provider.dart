import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_insights_model.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_model.dart';
import 'package:nidusjob_mobile/src/features/dashboard/repository/dashboard_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class DashboardNotifier extends AsyncNotifier<DashboardModel> {
  late DashboardRepository _repo;

  @override
  Future<DashboardModel> build() async {
    _repo = DashboardRepository(dio: ref.read(dioProvider));
    final result = await _repo.getDashboard();
    return result.fold(
      (failure) => throw Exception(failure.message),
      (data) => data,
    );
  }
}

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardModel>(
  DashboardNotifier.new,
);

/// Pipeline, weekly activity, next steps, closing-soon jobs.
final dashboardInsightsProvider =
    FutureProvider<DashboardInsightsModel>((ref) async {
  final result =
      await DashboardRepository(dio: ref.read(dioProvider)).getInsights();
  return result.fold((f) => throw f.message, (d) => d);
});
