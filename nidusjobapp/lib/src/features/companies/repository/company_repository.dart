import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class CompanyRepository {
  final Dio _dio;

  const CompanyRepository({required Dio dio}) : _dio = dio;

  Future<
          Either<Failure,
              ({List<CompanyModel> companies, bool hasMore, int? total})>>
      getCompanies({String? search, int page = 1}) async {
    try {
      final params = <String, dynamic>{'page': page};
      if (search != null && search.isNotEmpty) params['search'] = search;
      final resp =
          await _dio.get(CompanyEndpoints.list, queryParameters: params);
      final body = resp.data as Map<String, dynamic>;
      final data = (body['data'] as List<dynamic>)
          .map((e) => CompanyModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = body['meta'] as Map<String, dynamic>?;
      final hasMore = meta?['has_next'] as bool? ?? false;
      final total = (meta?['total_count'] as num?)?.toInt();
      return right((companies: data, hasMore: hasMore, total: total));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<CompanyProfile> getCompanyDetail(String slug) async {
    try {
      final resp = await _dio.get(CompanyEndpoints.detail(slug));
      final data =
          (resp.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      return right(CompanyProfile.fromJson(data));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<bool> toggleSaveCompany(int companyId) async {
    try {
      final resp = await _dio.post(
        CompanyEndpoints.toggleSave,
        data: {'company_id': companyId},
      );
      final isSaved = resp.data['is_saved'] as bool? ?? false;
      return right(isSaved);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<List<CompanyModel>> getFollowedCompanies() async {
    try {
      final resp = await _dio.get(
        CompanyEndpoints.followingCompanies,
        queryParameters: {'page_size': 100},
      );
      final body = resp.data as Map<String, dynamic>;
      final data = (body['data'] as List<dynamic>)
          .map((e) => CompanyModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return right(data);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Returns the server's new follower count (null if it didn't send one).
  FutureEither<int?> followCompany(String slug, {required bool follow}) async {
    try {
      final resp = follow
          ? await _dio.post(CompanyEndpoints.follow(slug))
          : await _dio.delete(CompanyEndpoints.follow(slug));
      final body = resp.data;
      final data = body is Map<String, dynamic> ? body['data'] : null;
      final count = data is Map<String, dynamic>
          ? data['followers_count']
          : (body is Map<String, dynamic> ? body['followers_count'] : null);
      return right(count is num ? count.toInt() : null);
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // GET /auth/profile/saved-companies/
  FutureEither<List<CompanyModel>> getSavedCompanies() async {
    try {
      final resp = await _dio.get(
        CompanyEndpoints.savedCompanies,
        queryParameters: {'page_size': 100},
      );
      // Like the web's getSavedCompanies: { data: [...] } or a plain list.
      final body = resp.data;
      final List<dynamic> raw = body is List
          ? body
          : body is Map<String, dynamic>
              ? ((body['data'] ?? body['results']) as List<dynamic>? ?? [])
              : [];
      final data = raw
          .whereType<Map<String, dynamic>>()
          .map(CompanyModel.fromJson)
          .toList();
      return right(data);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
