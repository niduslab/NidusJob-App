import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

class ApplicationsMeta {
  final int total;
  final int submitted;
  final int underReview;
  final int shortlisted;
  final int accepted;
  final int rejected;

  const ApplicationsMeta({
    required this.total,
    required this.submitted,
    required this.underReview,
    required this.shortlisted,
    required this.accepted,
    required this.rejected,
  });

  factory ApplicationsMeta.fromJson(Map<String, dynamic> json) =>
      ApplicationsMeta(
        total: json['total_applications'] as int? ?? 0,
        submitted: json['submitted'] as int? ?? 0,
        underReview: json['under_review'] as int? ?? 0,
        shortlisted: (json['shortlisted'] as int? ?? 0) +
            (json['silver_candidate'] as int? ?? 0),
        accepted: json['accepted'] as int? ?? 0,
        rejected: json['rejected'] as int? ?? 0,
      );

  static const empty = ApplicationsMeta(
    total: 0,
    submitted: 0,
    underReview: 0,
    shortlisted: 0,
    accepted: 0,
    rejected: 0,
  );
}

class ApplicationsPage {
  final List<ApplicationModel> applications;
  final ApplicationsMeta meta;

  const ApplicationsPage({
    required this.applications,
    required this.meta,
  });
}

class ApplicationsRepository {
  final Dio _dio;

  const ApplicationsRepository({required Dio dio}) : _dio = dio;

  FutureEither<ApplicationsPage> getMyApplications() async {
    try {
      final resp =
          await _dio.get(ApplicationsEndpoints.myApplications);
      final data = resp.data['data'] as List<dynamic>;
      final applications = data
          .map((j) =>
              ApplicationModel.fromJson(j as Map<String, dynamic>))
          .toList();
      final metaJson =
          resp.data['meta'] as Map<String, dynamic>? ?? {};
      final meta = ApplicationsMeta.fromJson(metaJson);
      return right(ApplicationsPage(
          applications: applications, meta: meta));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
