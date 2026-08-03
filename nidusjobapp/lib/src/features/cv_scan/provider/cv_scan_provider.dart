import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/model/parsed_cv.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/repository/cv_scan_repository.dart';
import 'package:nidusjob_mobile/src/features/profile/model/education_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/skill_model.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/validators.dart';

final cvScanRepositoryProvider = Provider<CvScanRepository>(
  (ref) => CvScanRepository(dio: ref.read(dioProvider)),
);

final cvImportControllerProvider = Provider<CvImportController>(
  (ref) => CvImportController(ref),
);

/// Summary of a client-side multi-POST save. Partial failures are tolerated —
/// each record is saved independently and counted here.
class CvSaveResult {
  final int saved;
  final int skipped;
  final int failed;
  final List<String> errors;

  const CvSaveResult({
    required this.saved,
    required this.skipped,
    required this.failed,
    required this.errors,
  });

  bool get anyFailure => failed > 0;
}

class CvImportController {
  final Ref _ref;
  CvImportController(this._ref);

  Future<Either<Failure, ParsedCv>> parse(String cvText) =>
      _ref.read(cvScanRepositoryProvider).parseCvText(cvText);

  /// Saves the confirmed CV into the profile, mirroring the web flow:
  /// one profile PATCH plus a POST per sub-resource record. Never throws —
  /// per-record failures are collected into [CvSaveResult].
  Future<CvSaveResult> save(ParsedCv cv) async {
    int saved = 0, skipped = 0, failed = 0;
    final errors = <String>[];

    void tally(String? err, {required String label}) {
      if (err == null) {
        saved++;
      } else {
        failed++;
        if (errors.length < 5) errors.add('$label: $err');
      }
    }

    // ── Personal info (single PATCH) ──────────────────────────────────
    final personalErr =
        await _ref.read(profileProvider.notifier).updatePersonalInfo(
              fullName: cv.fullName.isEmpty ? null : cv.fullName,
              phoneNumber: cv.phoneNumber.isEmpty ? null : cv.phoneNumber,
              professionalHeadline:
                  cv.professionalHeadline.isEmpty ? null : cv.professionalHeadline,
              currentJobTitle:
                  cv.currentJobTitle.isEmpty ? null : cv.currentJobTitle,
              currentCompany:
                  cv.currentCompany.isEmpty ? null : cv.currentCompany,
              yearsOfExperience: cv.yearsOfExperience,
              dateOfBirth: DateNormalizer.toIso(cv.dateOfBirth),
              gender: _mapGender(cv.gender),
              address: cv.address.isEmpty ? null : cv.address,
              city: cv.city.isEmpty ? null : cv.city,
              stateProvince: cv.state.isEmpty ? null : cv.state,
              zipCode: cv.zipCode.isEmpty ? null : cv.zipCode,
              linkedinUrl: cv.linkedinUrl.isEmpty ? null : cv.linkedinUrl,
              githubUrl: cv.githubUrl.isEmpty ? null : cv.githubUrl,
              portfolioUrl: cv.portfolioUrl.isEmpty ? null : cv.portfolioUrl,
            );
    tally(personalErr, label: 'Personal info');

    if (Validators.isNotBlank(cv.professionalSummary)) {
      final aboutErr = await _ref
          .read(profileProvider.notifier)
          .updateAbout(cv.professionalSummary.trim());
      tally(aboutErr, label: 'Summary');
    }

    // ── Work experience ───────────────────────────────────────────────
    for (final w in cv.work) {
      final start = DateNormalizer.toIso(w.startDate);
      if (!Validators.isNotBlank(w.jobTitle) ||
          !Validators.isNotBlank(w.companyName) ||
          start == null) {
        skipped++;
        continue;
      }
      final end = DateNormalizer.toIso(w.endDate);
      final isCurrent = w.isCurrent || end == null;
      final err = await _ref.read(workExperienceProvider.notifier).create(
            jobTitle: w.jobTitle.trim(),
            companyName: w.companyName.trim(),
            employmentType: _mapEmploymentType(w.employmentType),
            isCurrent: isCurrent,
            startDate: start,
            endDate: isCurrent ? null : end,
            description: w.description.isEmpty ? null : w.description.trim(),
          );
      tally(err, label: 'Work "${w.jobTitle}"');
    }

    // ── Education ──────────────────────────────────────────────────────
    for (final e in cv.education) {
      final start = DateNormalizer.toIso(e.startDate);
      if (!Validators.isNotBlank(e.institutionName) ||
          !Validators.isNotBlank(e.degree) ||
          start == null) {
        skipped++;
        continue;
      }
      final end = DateNormalizer.toIso(e.endDate);
      final isCurrent = e.isCurrent || end == null;
      final major = e.fieldOfStudy.isNotEmpty ? e.fieldOfStudy.trim() : 'General';
      final err = await _ref.read(educationProvider.notifier).create(
            degree: _mapDegree(e.degree),
            major: major,
            institutionName: e.institutionName.trim(),
            isCurrent: isCurrent,
            startDate: start,
            endDate: isCurrent ? null : end,
            grade: e.grade.isEmpty ? null : e.grade.trim(),
            description: e.description.isEmpty ? null : e.description.trim(),
          );
      tally(err, label: 'Education "${e.institutionName}"');
    }

    // ── Skills (dedup vs existing + within batch) ──────────────────────
    final existingSkills = _ref
        .read(skillProvider)
        .asData
        ?.value
        .map((s) => s.skillName.toLowerCase())
        .toSet() ??
        <String>{};
    for (final s in cv.skills) {
      final name = s.skillName.trim();
      if (name.isEmpty) {
        skipped++;
        continue;
      }
      if (existingSkills.contains(name.toLowerCase())) {
        skipped++;
        continue;
      }
      existingSkills.add(name.toLowerCase());
      final err = await _ref.read(skillProvider.notifier).create(
            skillName: name,
            proficiencyLevel: _mapProficiency(s.proficiencyLevel),
            yearsOfExperience: s.yearsOfExperience,
            skillsCategory: _mapCategory(s.skillsCategory),
          );
      tally(err, label: 'Skill "$name"');
    }

    // ── Projects (start_date required) ─────────────────────────────────
    for (final p in cv.projects) {
      final start = DateNormalizer.toIso(p.startDate);
      if (!Validators.isNotBlank(p.projectName) ||
          !Validators.isNotBlank(p.projectDescription) ||
          start == null) {
        skipped++;
        continue;
      }
      final end = DateNormalizer.toIso(p.endDate);
      final isOngoing = p.isOngoing || end == null;
      final err = await _ref.read(projectProvider.notifier).create(
            projectName: p.projectName.trim(),
            projectDescription: p.projectDescription.trim(),
            technologiesUsed: p.technologiesUsed,
            isOngoing: isOngoing,
            startDate: start,
            endDate: isOngoing ? null : end,
            projectUrl: p.projectUrl.isEmpty ? null : p.projectUrl.trim(),
            githubUrl: p.githubUrl.isEmpty ? null : p.githubUrl.trim(),
          );
      tally(err, label: 'Project "${p.projectName}"');
    }

    // ── Certifications (issue_date required) ───────────────────────────
    for (final c in cv.certifications) {
      final issue = DateNormalizer.toIso(c.issuedDate);
      if (!Validators.isNotBlank(c.certificationName) ||
          !Validators.isNotBlank(c.issuingOrganization) ||
          issue == null) {
        skipped++;
        continue;
      }
      final exp = DateNormalizer.toIso(c.expirationDate);
      final doesNotExpire = c.doesNotExpire || exp == null;
      final err = await _ref.read(certificationProvider.notifier).create(
            certificationName: c.certificationName.trim(),
            issuingOrganization: c.issuingOrganization.trim(),
            issueDate: issue,
            doesNotExpire: doesNotExpire,
            expirationDate: doesNotExpire ? null : exp,
            credentialUrl: c.credentialUrl.isEmpty ? null : c.credentialUrl.trim(),
          );
      tally(err, label: 'Certification "${c.certificationName}"');
    }

    return CvSaveResult(
      saved: saved,
      skipped: skipped,
      failed: failed,
      errors: errors,
    );
  }

  // ── Field mapping (parser free text → backend enum values) ───────────

  String _mapEmploymentType(String raw) {
    final t = raw.toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '_');
    const valid = {
      'full_time', 'part_time', 'contract', 'freelance',
      'internship', 'temporary', 'volunteer',
    };
    if (valid.contains(t)) return t;
    if (t.contains('full')) return 'full_time';
    if (t.contains('part')) return 'part_time';
    if (t.contains('intern')) return 'internship';
    if (t.contains('contract')) return 'contract';
    if (t.contains('freelance')) return 'freelance';
    if (t.contains('temp')) return 'temporary';
    if (t.contains('volunteer')) return 'volunteer';
    return 'full_time';
  }

  String _mapDegree(String raw) {
    final t = raw.toLowerCase().trim();
    for (final o in EducationModel.degreeOptions) {
      if (t == o['value'] || t == o['label']!.toLowerCase()) return o['value']!;
    }
    if (t.contains('bachelor') || t.contains('b.sc') || t.contains('bsc') ||
        t.contains('b.a') || t.contains('undergrad')) {
      return 'bachelor';
    }
    if (t.contains('master') || t.contains('m.sc') || t.contains('msc') ||
        t.contains('mba') || t.contains('m.a')) {
      return 'master';
    }
    if (t.contains('phd') || t.contains('doctor')) return 'phd';
    if (t.contains('high school') || t.contains('secondary')) return 'high_school';
    if (t.contains('diploma')) return 'diploma';
    if (t.contains('associate')) return 'associate';
    if (t.contains('professional')) return 'professional';
    if (t.contains('certificate') || t.contains('certification')) return 'certificate';
    return 'bachelor';
  }

  String? _mapProficiency(String raw) {
    final t = raw.toLowerCase().trim();
    const valid = {'beginner', 'intermediate', 'advanced', 'expert'};
    return valid.contains(t) ? t : null;
  }

  String? _mapCategory(String raw) {
    if (raw.trim().isEmpty) return null;
    final byLabel = SkillModel.categoryValueFromLabel(raw.trim());
    if (byLabel != null) return byLabel;
    final snake = raw.toLowerCase().trim().replaceAll(RegExp(r'[\s\-]+'), '_');
    return SkillModel.categoryValues.contains(snake) ? snake : null;
  }

  String? _mapGender(String raw) {
    final t = raw.toLowerCase().trim();
    if (t.isEmpty) return null;
    const valid = {'male', 'female', 'other', 'na'};
    if (valid.contains(t)) return t;
    if (t.contains('male') && !t.contains('female')) return 'male';
    if (t.contains('female')) return 'female';
    if (t.contains('other')) return 'other';
    if (t.contains('prefer not') || t.contains('not specified') || t.contains('n/a')) {
      return 'na';
    }
    return null;
  }
}
