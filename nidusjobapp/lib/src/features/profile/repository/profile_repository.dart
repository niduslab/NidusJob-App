import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/profile/model/certification_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/education_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/profile_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/project_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/skill_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/work_experience_model.dart';
import 'package:nidusjob_mobile/src/features/profile/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

class ProfileRepository {
  final Dio _dio;

  const ProfileRepository({required Dio dio}) : _dio = dio;

  // ── Profile ──────────────────────────────────────────────────────

  FutureEither<ProfileModel> getProfile() async {
    try {
      final res = await _dio.get(ProfileEndpoints.profile);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ProfileModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<ProfileModel> updateAbout(String summary) async {
    try {
      final res = await _dio.patch(
        ProfileEndpoints.profile,
        data: {'professional_summary': summary},
      );
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ProfileModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Work Experience ───────────────────────────────────────────────

  FutureEither<List<WorkExperienceModel>> getWorkExperiences() async {
    try {
      final res = await _dio.get(ProfileEndpoints.workExperience);
      final list = res.data['data'] as List<dynamic>;
      return right(list
          .cast<Map<String, dynamic>>()
          .map(WorkExperienceModel.fromJson)
          .toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<WorkExperienceModel> createWorkExperience({
    required String jobTitle,
    required String companyName,
    required String employmentType,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? description,
  }) async {
    try {
      final body = <String, dynamic>{
        'job_title': jobTitle,
        'company_name': companyName,
        'employment_type': employmentType,
        'is_current': isCurrent,
        'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
        if (description != null && description.isNotEmpty)
          'description': description,
      };
      final res = await _dio.post(ProfileEndpoints.workExperience, data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(WorkExperienceModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<WorkExperienceModel> updateWorkExperience({
    required int id,
    required String jobTitle,
    required String companyName,
    required String employmentType,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? description,
  }) async {
    try {
      final body = <String, dynamic>{
        'job_title': jobTitle,
        'company_name': companyName,
        'employment_type': employmentType,
        'is_current': isCurrent,
        'start_date': startDate,
        'end_date': isCurrent ? null : endDate,
        if (description != null) 'description': description,
      };
      final res = await _dio.patch(
        ProfileEndpoints.workExperienceById(id),
        data: body,
      );
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(WorkExperienceModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteWorkExperience(int id) async {
    try {
      await _dio.delete(ProfileEndpoints.workExperienceById(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Education ────────────────────────────────────────────────────

  FutureEither<List<EducationModel>> getEducations() async {
    try {
      final res = await _dio.get(ProfileEndpoints.education);
      final list = res.data['data'] as List<dynamic>;
      return right(list
          .cast<Map<String, dynamic>>()
          .map(EducationModel.fromJson)
          .toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<EducationModel> createEducation({
    required String degree,
    required String major,
    required String institutionName,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? grade,
    String? description,
  }) async {
    try {
      final body = <String, dynamic>{
        'degree': degree,
        'major': major,
        'institution_name': institutionName,
        'field_of_study': major,
        'is_current': isCurrent,
        'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
        if (grade != null && grade.isNotEmpty) 'grade': grade,
        if (description != null && description.isNotEmpty)
          'description': description,
      };
      final res = await _dio.post(ProfileEndpoints.education, data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(EducationModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<EducationModel> updateEducation({
    required int id,
    required String degree,
    required String major,
    required String institutionName,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? grade,
    String? description,
  }) async {
    try {
      final body = <String, dynamic>{
        'degree': degree,
        'major': major,
        'institution_name': institutionName,
        'field_of_study': major,
        'is_current': isCurrent,
        'start_date': startDate,
        'end_date': isCurrent ? null : endDate,
        'grade': grade ?? '',
        if (description != null) 'description': description,
      };
      final res = await _dio.patch(
        ProfileEndpoints.educationById(id),
        data: body,
      );
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(EducationModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteEducation(int id) async {
    try {
      await _dio.delete(ProfileEndpoints.educationById(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Skills ───────────────────────────────────────────────────────────────────

  FutureEither<List<SkillModel>> getSkills() async {
    try {
      final res = await _dio.get(ProfileEndpoints.skills);
      final list = res.data['data'] as List<dynamic>;
      return right(list.cast<Map<String, dynamic>>().map(SkillModel.fromJson).toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<SkillModel> createSkill({
    required String skillName,
    String? proficiencyLevel,
    int? yearsOfExperience,
    String? skillsCategory,
  }) async {
    try {
      final body = <String, dynamic>{
        'skill_name': skillName,
        if (proficiencyLevel != null) 'proficiency_level': proficiencyLevel,
        if (yearsOfExperience != null) 'years_of_experience': yearsOfExperience,
        if (skillsCategory != null && skillsCategory.isNotEmpty)
          'skills_category': skillsCategory,
      };
      final res = await _dio.post(ProfileEndpoints.skills, data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(SkillModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<SkillModel> editSkill({
    required int id,
    required String skillName,
    String? proficiencyLevel,
    int? yearsOfExperience,
    String? skillsCategory,
  }) async {
    try {
      final body = <String, dynamic>{
        'skill_name': skillName,
        'proficiency_level': proficiencyLevel,
        'years_of_experience': yearsOfExperience,
        'skills_category': skillsCategory ?? '',
      };
      final res = await _dio.patch(ProfileEndpoints.skillById(id), data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(SkillModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteSkill(int id) async {
    try {
      await _dio.delete(ProfileEndpoints.skillById(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Projects ─────────────────────────────────────────────────────────────────

  FutureEither<List<ProjectModel>> getProjects() async {
    try {
      final res = await _dio.get(ProfileEndpoints.projects);
      final raw = res.data['data'];
      final list = (raw is Map ? raw['projects'] ?? raw : raw) as List<dynamic>;
      return right(list.cast<Map<String, dynamic>>().map(ProjectModel.fromJson).toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<ProjectModel> createProject({
    required String projectName,
    required String projectDescription,
    required List<String> technologiesUsed,
    required bool isOngoing,
    required String startDate,
    String? endDate,
    String? projectUrl,
    String? githubUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'project_name': projectName,
        'project_description': projectDescription,
        'technologies_used': technologiesUsed,
        'is_ongoing': isOngoing,
        'start_date': startDate,
        'end_date': isOngoing ? null : endDate,
        if (projectUrl != null && projectUrl.isNotEmpty) 'project_url': projectUrl,
        if (githubUrl != null && githubUrl.isNotEmpty) 'github_url': githubUrl,
      };
      final res = await _dio.post(ProfileEndpoints.projects, data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ProjectModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<ProjectModel> editProject({
    required int id,
    required String projectName,
    required String projectDescription,
    required List<String> technologiesUsed,
    required bool isOngoing,
    required String startDate,
    String? endDate,
    String? projectUrl,
    String? githubUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'project_name': projectName,
        'project_description': projectDescription,
        'technologies_used': technologiesUsed,
        'is_ongoing': isOngoing,
        'start_date': startDate,
        'end_date': isOngoing ? null : endDate,
        'project_url': projectUrl ?? '',
        'github_url': githubUrl ?? '',
      };
      final res = await _dio.patch(ProfileEndpoints.projectById(id), data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ProjectModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteProject(int id) async {
    try {
      await _dio.delete(ProfileEndpoints.projectById(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Certifications ────────────────────────────────────────────────────────────

  FutureEither<List<CertificationModel>> getCertifications() async {
    try {
      final res = await _dio.get(ProfileEndpoints.certifications);
      final raw = res.data['data'];
      final list = (raw is Map ? raw['certifications'] ?? raw : raw) as List<dynamic>;
      return right(list.cast<Map<String, dynamic>>().map(CertificationModel.fromJson).toList());
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<CertificationModel> createCertification({
    required String certificationName,
    required String issuingOrganization,
    required String issueDate,
    required bool doesNotExpire,
    String? expirationDate,
    String? credentialId,
    String? credentialUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'certification_name': certificationName,
        'issuing_organization': issuingOrganization,
        'issue_date': issueDate,
        'does_not_expire': doesNotExpire,
        'expiration_date': doesNotExpire ? null : expirationDate,
        if (credentialId != null && credentialId.isNotEmpty) 'credential_id': credentialId,
        if (credentialUrl != null && credentialUrl.isNotEmpty) 'credential_url': credentialUrl,
      };
      final res = await _dio.post(ProfileEndpoints.certifications, data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(CertificationModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<CertificationModel> editCertification({
    required int id,
    required String certificationName,
    required String issuingOrganization,
    required String issueDate,
    required bool doesNotExpire,
    String? expirationDate,
    String? credentialId,
    String? credentialUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'certification_name': certificationName,
        'issuing_organization': issuingOrganization,
        'issue_date': issueDate,
        'does_not_expire': doesNotExpire,
        'expiration_date': doesNotExpire ? null : expirationDate,
        'credential_id': credentialId ?? '',
        'credential_url': credentialUrl ?? '',
      };
      final res = await _dio.patch(ProfileEndpoints.certificationById(id), data: body);
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(CertificationModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> deleteCertification(int id) async {
    try {
      await _dio.delete(ProfileEndpoints.certificationById(id));
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── Personal Info ─────────────────────────────────────────────────────────────

  FutureEither<ProfileModel> updatePersonalInfo({
    String? fullName,
    String? phoneNumber,
    String? professionalHeadline,
    String? currentJobTitle,
    String? currentCompany,
    int? yearsOfExperience,
    String? currentSalary,
    String? expectedSalary,
    String? dateOfBirth,
    String? gender,
    String? address,
    String? city,
    String? state,
    String? zipCode,
    String? linkedinUrl,
    String? githubUrl,
    String? portfolioUrl,
    List<String>? preferredJobTypes,
    List<String>? preferredLocations,
    String? profileImagePath,
  }) async {
    try {
      final profileUrls = [
        linkedinUrl ?? '',
        githubUrl ?? '',
        portfolioUrl ?? '',
      ];
      final jobTypes = preferredJobTypes ?? [];
      final locations = preferredLocations ?? [];

      dynamic data;
      if (profileImagePath != null) {
        final fileName = profileImagePath.split(RegExp(r'[/\\]')).last;
        data = FormData.fromMap({
          if (fullName != null) 'full_name': fullName,
          if (phoneNumber != null) 'phone_number': phoneNumber,
          if (professionalHeadline != null)
            'professional_headline': professionalHeadline,
          if (currentJobTitle != null) 'current_job_title': currentJobTitle,
          if (currentCompany != null) 'current_company': currentCompany,
          if (yearsOfExperience != null)
            'years_of_experience': yearsOfExperience.toString(),
          if (currentSalary != null) 'current_salary': currentSalary,
          if (expectedSalary != null) 'expected_salary': expectedSalary,
          if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
          if (gender != null) 'gender': gender,
          if (address != null) 'address': address,
          if (city != null) 'city': city,
          if (state != null) 'state': state,
          if (zipCode != null) 'zip_code': zipCode,
          'profile_urls': profileUrls,
          'preferred_job_types': jobTypes,
          'preferred_locations': locations,
          'profile_image':
              await MultipartFile.fromFile(profileImagePath, filename: fileName),
        });
      } else {
        data = <String, dynamic>{
          if (fullName != null) 'full_name': fullName,
          if (phoneNumber != null) 'phone_number': phoneNumber,
          if (professionalHeadline != null)
            'professional_headline': professionalHeadline,
          if (currentJobTitle != null) 'current_job_title': currentJobTitle,
          if (currentCompany != null) 'current_company': currentCompany,
          'years_of_experience': yearsOfExperience,
          'current_salary': currentSalary,
          'expected_salary': expectedSalary,
          if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
          if (gender != null) 'gender': gender,
          'address': address ?? '',
          'city': city ?? '',
          'state': state ?? '',
          'zip_code': zipCode ?? '',
          'profile_urls': profileUrls,
          'preferred_job_types': jobTypes,
          'preferred_locations': locations,
        };
      }

      final res = await _dio.patch(ProfileEndpoints.profile, data: data);
      final responseData =
          (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(ProfileModel.fromJson(responseData));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  // ── AI CV Parser ─────────────────────────────────────────────────────────────

  FutureEither<Map<String, dynamic>> parseCvAndCreateProfile({
    required String filePath,
  }) async {
    try {
      final fileName = filePath.split(RegExp(r'[/\\]')).last;
      final formData = FormData.fromMap({
        'cv_file': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      final res = await _dio.post(
        ProfileEndpoints.cvParserOneClick,
        data: formData,
      );
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(data);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
