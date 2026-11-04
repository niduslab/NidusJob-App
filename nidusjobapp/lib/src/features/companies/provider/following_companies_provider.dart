import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/repository/company_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

class FollowingCompaniesNotifier extends PaginatedListNotifier<CompanyModel> {
  late CompanyRepository _repo;

  @override
  void init() {
    _repo = CompanyRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<List<CompanyModel>> fetchItems() async {
    final result = await _repo.getFollowedCompanies();
    return result.fold((f) => throw f.message, (list) => list);
  }

  @override
  bool matchesSearch(CompanyModel company, String query) {
    final q = query.toLowerCase();
    return company.name.toLowerCase().contains(q) ||
        (company.industry?.toLowerCase().contains(q) ?? false) ||
        (company.location?.toLowerCase().contains(q) ?? false);
  }

  Future<String?> unfollow(String slug) async {
    final updated = state.allItems.where((c) => c.slug != slug).toList();
    replaceAll(updated);
    final result = await _repo.followCompany(slug, follow: false);
    return result.fold(
      (f) {
        refresh();
        return f.message;
      },
      (_) => null,
    );
  }
}

final followingCompaniesProvider = NotifierProvider<FollowingCompaniesNotifier,
    PaginatedListState<CompanyModel>>(FollowingCompaniesNotifier.new);
