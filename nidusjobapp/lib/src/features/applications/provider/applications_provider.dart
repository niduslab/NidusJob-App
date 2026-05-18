import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

class ApplicationsNotifier
    extends BackendPaginatedNotifier<ApplicationModel> {
  late ApplicationsRepository _repo;
  Map<String, int> _counts = ApplicationsPage.empty.counts;

  @override
  void init() {
    _repo = ApplicationsRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<({List<ApplicationModel> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final result = await _repo.getMyApplications(
      search: search,
      // 'all' means "no filter" — don't send the param.
      status: (filter == null || filter == 'all') ? null : filter,
      page: page,
    );
    return result.fold(
      (f) => throw f.message,
      (page) {
        // Backend meta is scoped to the request — when a filter or search is
        // applied, counts are narrowed. Only treat the unfiltered/unsearched
        // response as canonical so the tab badges stay stable across tabs.
        final isUnscoped = (filter == null || filter == 'all') &&
            (search == null || search.isEmpty);
        if (isUnscoped) {
          _counts = page.counts;
        }
        return (items: page.applications, hasMore: page.hasMore);
      },
    );
  }

  /// Latest per-status counts from the backend `meta` envelope.
  /// Updates on every fetch (search/filter/refresh/loadMore).
  Map<String, int> statusCounts() => _counts;
}

final applicationsProvider = NotifierProvider<ApplicationsNotifier,
    BackendPaginatedState<ApplicationModel>>(ApplicationsNotifier.new);
