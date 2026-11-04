import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/model/certification_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/education_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/profile_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/project_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/skill_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/work_experience_model.dart';
import 'package:nidusjob_mobile/src/features/profile/repository/profile_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

// ── Profile / About ──────────────────────────────────────────────────────────

class ProfileNotifier extends AsyncNotifier<ProfileModel?> {
  late ProfileRepository _repo;

  @override
  Future<ProfileModel?> build() async {
    _repo = ProfileRepository(dio: ref.read(dioProvider));
    final result = await _repo.getProfile();
    return result.fold((_) => null, (p) => p);
  }

  Future<String?> updateAbout(String summary) async {
    final result = await _repo.updateAbout(summary);
    return result.fold(
      (f) => f.message,
      (p) {
        state = AsyncData(p);
        return null;
      },
    );
  }

  Future<String?> updatePersonalInfo({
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
    String? stateProvince,
    String? zipCode,
    String? linkedinUrl,
    String? githubUrl,
    String? portfolioUrl,
    List<String>? preferredJobTypes,
    List<String>? preferredLocations,
    String? profileImagePath,
  }) async {
    // full_name/phone_number live on the User model, not JobSeekerProfile —
    // the jobseeker profile endpoint below has no such fields and silently
    // drops them, so they're saved separately here first.
    if (fullName != null || phoneNumber != null) {
      final accountErr = await ref.read(authProvider.notifier).updateAccountInfo(
            fullName: fullName,
            phoneNumber: phoneNumber,
          );
      if (accountErr != null) return accountErr;
    }

    final result = await _repo.updatePersonalInfo(
      professionalHeadline: professionalHeadline,
      currentJobTitle: currentJobTitle,
      currentCompany: currentCompany,
      yearsOfExperience: yearsOfExperience,
      currentSalary: currentSalary,
      expectedSalary: expectedSalary,
      dateOfBirth: dateOfBirth,
      gender: gender,
      address: address,
      city: city,
      state: stateProvince,
      zipCode: zipCode,
      linkedinUrl: linkedinUrl,
      githubUrl: githubUrl,
      portfolioUrl: portfolioUrl,
      preferredJobTypes: preferredJobTypes,
      preferredLocations: preferredLocations,
      profileImagePath: profileImagePath,
    );
    String? err;
    result.fold<void>(
      (f) { err = f.message; },
      (p) { state = AsyncData<ProfileModel?>(p); },
    );
    return err;
  }

  Future<String?> deleteAvatar() async {
    final result = await _repo.deleteAvatar();
    return result.fold(
      (f) => f.message,
      (_) {
        ref.invalidateSelf();
        return null;
      },
    );
  }

  /// The one-click-profile-creation endpoint only parses the CV and returns
  /// structured data — it never persists anything server-side (confirmed
  /// against the backend and the web client, which also does its own
  /// section-by-section saving after this call). The caller is responsible
  /// for review + actually saving via [CvImportController.save].
  Future<({String? error, Map<String, dynamic>? data})> parseCv(
    String filePath,
  ) async {
    final result = await _repo.parseCvAndCreateProfile(filePath: filePath);
    return result.fold(
      (f) => (error: f.message, data: null),
      (data) => (error: null, data: data),
    );
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, ProfileModel?>(
  ProfileNotifier.new,
);

// ── Work Experience ───────────────────────────────────────────────────────────

class WorkExperienceNotifier extends AsyncNotifier<List<WorkExperienceModel>> {
  late ProfileRepository _repo;

  @override
  Future<List<WorkExperienceModel>> build() async {
    _repo = ProfileRepository(dio: ref.read(dioProvider));
    final result = await _repo.getWorkExperiences();
    return result.fold((_) => [], (list) => list);
  }

  List<WorkExperienceModel> get _current => state.asData?.value ?? [];

  Future<String?> create({
    required String jobTitle,
    required String companyName,
    required String employmentType,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? description,
  }) async {
    final result = await _repo.createWorkExperience(
      jobTitle: jobTitle,
      companyName: companyName,
      employmentType: employmentType,
      isCurrent: isCurrent,
      startDate: startDate,
      endDate: endDate,
      description: description,
    );
    return result.fold(
      (f) => f.message,
      (item) {
        state = AsyncData([..._current, item]);
        return null;
      },
    );
  }

  Future<String?> edit({
    required int id,
    required String jobTitle,
    required String companyName,
    required String employmentType,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? description,
  }) async {
    final result = await _repo.updateWorkExperience(
      id: id,
      jobTitle: jobTitle,
      companyName: companyName,
      employmentType: employmentType,
      isCurrent: isCurrent,
      startDate: startDate,
      endDate: endDate,
      description: description,
    );
    return result.fold(
      (f) => f.message,
      (updated) {
        final list = [..._current];
        final idx = list.indexWhere((e) => e.experienceId == id);
        if (idx != -1) list[idx] = updated;
        state = AsyncData(list);
        return null;
      },
    );
  }

  Future<String?> delete(int id) async {
    final result = await _repo.deleteWorkExperience(id);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current.where((e) => e.experienceId != id).toList());
        return null;
      },
    );
  }
}

final workExperienceProvider =
    AsyncNotifierProvider<WorkExperienceNotifier, List<WorkExperienceModel>>(
  WorkExperienceNotifier.new,
);

// ── Education ────────────────────────────────────────────────────────────────

class EducationNotifier extends AsyncNotifier<List<EducationModel>> {
  late ProfileRepository _repo;

  @override
  Future<List<EducationModel>> build() async {
    _repo = ProfileRepository(dio: ref.read(dioProvider));
    final result = await _repo.getEducations();
    return result.fold((_) => [], (list) => list);
  }

  List<EducationModel> get _current => state.asData?.value ?? [];

  Future<String?> create({
    required String degree,
    required String major,
    required String institutionName,
    required bool isCurrent,
    required String startDate,
    String? endDate,
    String? grade,
    String? description,
  }) async {
    final result = await _repo.createEducation(
      degree: degree,
      major: major,
      institutionName: institutionName,
      isCurrent: isCurrent,
      startDate: startDate,
      endDate: endDate,
      grade: grade,
      description: description,
    );
    return result.fold(
      (f) => f.message,
      (item) {
        state = AsyncData([..._current, item]);
        return null;
      },
    );
  }

  Future<String?> edit({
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
    final result = await _repo.updateEducation(
      id: id,
      degree: degree,
      major: major,
      institutionName: institutionName,
      isCurrent: isCurrent,
      startDate: startDate,
      endDate: endDate,
      grade: grade,
      description: description,
    );
    return result.fold(
      (f) => f.message,
      (updated) {
        final list = [..._current];
        final idx = list.indexWhere((e) => e.educationId == id);
        if (idx != -1) list[idx] = updated;
        state = AsyncData(list);
        return null;
      },
    );
  }

  Future<String?> delete(int id) async {
    final result = await _repo.deleteEducation(id);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current.where((e) => e.educationId != id).toList());
        return null;
      },
    );
  }
}

final educationProvider =
    AsyncNotifierProvider<EducationNotifier, List<EducationModel>>(
  EducationNotifier.new,
);

// ── Skills ────────────────────────────────────────────────────────────────────

class SkillNotifier extends AsyncNotifier<List<SkillModel>> {
  late ProfileRepository _repo;

  @override
  Future<List<SkillModel>> build() async {
    _repo = ProfileRepository(dio: ref.read(dioProvider));
    final result = await _repo.getSkills();
    return result.fold((_) => [], (list) => list);
  }

  List<SkillModel> get _current => state.asData?.value ?? [];

  Future<String?> create({
    required String skillName,
    String? proficiencyLevel,
    int? yearsOfExperience,
    String? skillsCategory,
  }) async {
    final result = await _repo.createSkill(
      skillName: skillName,
      proficiencyLevel: proficiencyLevel,
      yearsOfExperience: yearsOfExperience,
      skillsCategory: skillsCategory,
    );
    return result.fold(
      (f) => f.message,
      (item) {
        state = AsyncData([..._current, item]);
        return null;
      },
    );
  }

  Future<String?> edit({
    required int id,
    required String skillName,
    String? proficiencyLevel,
    int? yearsOfExperience,
    String? skillsCategory,
  }) async {
    final result = await _repo.editSkill(
      id: id,
      skillName: skillName,
      proficiencyLevel: proficiencyLevel,
      yearsOfExperience: yearsOfExperience,
      skillsCategory: skillsCategory,
    );
    return result.fold(
      (f) => f.message,
      (updated) {
        final list = [..._current];
        final idx = list.indexWhere((e) => e.skillId == id);
        if (idx != -1) list[idx] = updated;
        state = AsyncData(list);
        return null;
      },
    );
  }

  Future<String?> delete(int id) async {
    final result = await _repo.deleteSkill(id);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current.where((e) => e.skillId != id).toList());
        return null;
      },
    );
  }
}

final skillProvider =
    AsyncNotifierProvider<SkillNotifier, List<SkillModel>>(SkillNotifier.new);

// ── Projects ──────────────────────────────────────────────────────────────────

class ProjectNotifier extends AsyncNotifier<List<ProjectModel>> {
  late ProfileRepository _repo;

  @override
  Future<List<ProjectModel>> build() async {
    _repo = ProfileRepository(dio: ref.read(dioProvider));
    final result = await _repo.getProjects();
    return result.fold((_) => [], (list) => list);
  }

  List<ProjectModel> get _current => state.asData?.value ?? [];

  Future<String?> create({
    required String projectName,
    required String projectDescription,
    required List<String> technologiesUsed,
    required bool isOngoing,
    required String startDate,
    String? endDate,
    String? projectUrl,
    String? githubUrl,
  }) async {
    final result = await _repo.createProject(
      projectName: projectName,
      projectDescription: projectDescription,
      technologiesUsed: technologiesUsed,
      isOngoing: isOngoing,
      startDate: startDate,
      endDate: endDate,
      projectUrl: projectUrl,
      githubUrl: githubUrl,
    );
    return result.fold(
      (f) => f.message,
      (item) {
        state = AsyncData([..._current, item]);
        return null;
      },
    );
  }

  Future<String?> edit({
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
    final result = await _repo.editProject(
      id: id,
      projectName: projectName,
      projectDescription: projectDescription,
      technologiesUsed: technologiesUsed,
      isOngoing: isOngoing,
      startDate: startDate,
      endDate: endDate,
      projectUrl: projectUrl,
      githubUrl: githubUrl,
    );
    return result.fold(
      (f) => f.message,
      (updated) {
        final list = [..._current];
        final idx = list.indexWhere((e) => e.projectId == id);
        if (idx != -1) list[idx] = updated;
        state = AsyncData(list);
        return null;
      },
    );
  }

  Future<String?> delete(int id) async {
    final result = await _repo.deleteProject(id);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current.where((e) => e.projectId != id).toList());
        return null;
      },
    );
  }
}

final projectProvider =
    AsyncNotifierProvider<ProjectNotifier, List<ProjectModel>>(ProjectNotifier.new);

// ── Certifications ────────────────────────────────────────────────────────────

class CertificationNotifier extends AsyncNotifier<List<CertificationModel>> {
  late ProfileRepository _repo;

  @override
  Future<List<CertificationModel>> build() async {
    _repo = ProfileRepository(dio: ref.read(dioProvider));
    final result = await _repo.getCertifications();
    return result.fold((_) => [], (list) => list);
  }

  List<CertificationModel> get _current => state.asData?.value ?? [];

  Future<String?> create({
    required String certificationName,
    required String issuingOrganization,
    required String issueDate,
    required bool doesNotExpire,
    String? expirationDate,
    String? credentialId,
    String? credentialUrl,
  }) async {
    final result = await _repo.createCertification(
      certificationName: certificationName,
      issuingOrganization: issuingOrganization,
      issueDate: issueDate,
      doesNotExpire: doesNotExpire,
      expirationDate: expirationDate,
      credentialId: credentialId,
      credentialUrl: credentialUrl,
    );
    return result.fold(
      (f) => f.message,
      (item) {
        state = AsyncData([..._current, item]);
        return null;
      },
    );
  }

  Future<String?> edit({
    required int id,
    required String certificationName,
    required String issuingOrganization,
    required String issueDate,
    required bool doesNotExpire,
    String? expirationDate,
    String? credentialId,
    String? credentialUrl,
  }) async {
    final result = await _repo.editCertification(
      id: id,
      certificationName: certificationName,
      issuingOrganization: issuingOrganization,
      issueDate: issueDate,
      doesNotExpire: doesNotExpire,
      expirationDate: expirationDate,
      credentialId: credentialId,
      credentialUrl: credentialUrl,
    );
    return result.fold(
      (f) => f.message,
      (updated) {
        final list = [..._current];
        final idx = list.indexWhere((e) => e.certificationId == id);
        if (idx != -1) list[idx] = updated;
        state = AsyncData(list);
        return null;
      },
    );
  }

  Future<String?> delete(int id) async {
    final result = await _repo.deleteCertification(id);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current.where((e) => e.certificationId != id).toList());
        return null;
      },
    );
  }
}

final certificationProvider =
    AsyncNotifierProvider<CertificationNotifier, List<CertificationModel>>(
  CertificationNotifier.new,
);
