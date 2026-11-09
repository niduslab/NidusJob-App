import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/repository/company_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

// ── Companies list (backend-paginated) ───────────────────────────────────────

class CompaniesNotifier extends BackendPaginatedNotifier<CompanyModel> {
  late CompanyRepository _repo;

  /// Server's `meta.total_count` for the current search (null until loaded).
  /// Set just before the page lands in [state], so watchers see it.
  int? total;

  @override
  void init() {
    _repo = CompanyRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<({List<CompanyModel> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final result = await _repo.getCompanies(search: search, page: page);
    return result.fold(
      (f) => throw f.message,
      (r) {
        if (page == 1) total = r.total;
        return (items: r.companies, hasMore: r.hasMore);
      },
    );
  }

  Future<String?> toggleSave(int companyId) async {
    final flipped = state.items.map((c) {
      if (c.id == companyId) c.isSaved = !c.isSaved;
      return c;
    }).toList();
    replaceItems(flipped);
    final result = await _repo.toggleSaveCompany(companyId);
    return result.fold(
      (f) {
        final reverted = state.items.map((c) {
          if (c.id == companyId) c.isSaved = !c.isSaved;
          return c;
        }).toList();
        replaceItems(reverted);
        return f.message;
      },
      (_) => null,
    );
  }
}

final companiesProvider = NotifierProvider<CompaniesNotifier,
    BackendPaginatedState<CompanyModel>>(CompaniesNotifier.new);

// ── Feed preview: first 8 companies ──────────────────────────────────────────

final companiesPreviewProvider =
    FutureProvider.autoDispose<List<CompanyModel>>((ref) async {
  final repo = CompanyRepository(dio: ref.read(dioProvider));
  final result = await repo.getCompanies(page: 1);
  return result.fold(
    (_) => const [],
    (r) => r.companies.take(8).toList(),
  );
});
