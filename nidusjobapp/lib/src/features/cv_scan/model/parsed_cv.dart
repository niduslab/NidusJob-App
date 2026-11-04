/// Editable, mutable model of the CV-parser response
/// (`CVParseResponseSerializer` on the backend).
///
/// Fields are mutable on purpose: the review screen binds text controllers
/// straight to these so the user can fix OCR mistakes in place before saving.
library;

String _str(dynamic v) => v == null ? '' : v.toString().trim();

List<String> _strList(dynamic v) {
  if (v is List) return v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
  return [];
}

int? _intOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

class ParsedCv {
  // Vital contact
  String fullName;
  String email;
  String phoneNumber;
  String address;
  String city;
  String state;
  String zipCode;
  String country;

  // Personal extras
  String professionalHeadline;
  String professionalSummary;
  String currentJobTitle;
  String currentCompany;
  int? yearsOfExperience;
  String dateOfBirth;
  String gender;
  String linkedinUrl;
  String githubUrl;
  String portfolioUrl;

  List<CvWork> work;
  List<CvEducation> education;
  List<CvSkill> skills;
  List<CvProject> projects;
  List<CvCertification> certifications;

  ParsedCv({
    this.fullName = '',
    this.email = '',
    this.phoneNumber = '',
    this.address = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.country = '',
    this.professionalHeadline = '',
    this.professionalSummary = '',
    this.currentJobTitle = '',
    this.currentCompany = '',
    this.yearsOfExperience,
    this.dateOfBirth = '',
    this.gender = '',
    this.linkedinUrl = '',
    this.githubUrl = '',
    this.portfolioUrl = '',
    List<CvWork>? work,
    List<CvEducation>? education,
    List<CvSkill>? skills,
    List<CvProject>? projects,
    List<CvCertification>? certifications,
  })  : work = work ?? [],
        education = education ?? [],
        skills = skills ?? [],
        projects = projects ?? [],
        certifications = certifications ?? [];

  factory ParsedCv.fromJson(Map<String, dynamic> j) => ParsedCv(
        fullName: _str(j['full_name']),
        email: _str(j['email']),
        phoneNumber: _str(j['phone_number']),
        address: _str(j['address']),
        city: _str(j['city']),
        state: _str(j['state']),
        zipCode: _str(j['zip_code']),
        country: _str(j['country']),
        professionalHeadline: _str(j['professional_headline']),
        professionalSummary: _str(j['professional_summary']),
        currentJobTitle: _str(j['current_job_title']),
        currentCompany: _str(j['current_company']),
        yearsOfExperience: _intOrNull(j['years_of_experience']),
        dateOfBirth: _str(j['date_of_birth']),
        gender: _str(j['gender']),
        linkedinUrl: _str(j['linkedin_url']),
        githubUrl: _str(j['github_url']),
        portfolioUrl: _str(j['portfolio_url']),
        work: (j['work_experience'] as List? ?? [])
            .whereType<Map>()
            .map((e) => CvWork.fromJson(e.cast<String, dynamic>()))
            .toList(),
        education: (j['education'] as List? ?? [])
            .whereType<Map>()
            .map((e) => CvEducation.fromJson(e.cast<String, dynamic>()))
            .toList(),
        skills: (j['skills'] as List? ?? [])
            .whereType<Map>()
            .map((e) => CvSkill.fromJson(e.cast<String, dynamic>()))
            .toList(),
        projects: (j['projects'] as List? ?? [])
            .whereType<Map>()
            .map((e) => CvProject.fromJson(e.cast<String, dynamic>()))
            .toList(),
        certifications: (j['certifications'] as List? ?? [])
            .whereType<Map>()
            .map((e) => CvCertification.fromJson(e.cast<String, dynamic>()))
            .toList(),
      );
}

class CvWork {
  String jobTitle;
  String companyName;
  String employmentType;
  bool isCurrent;
  String startDate;
  String endDate;
  String description;

  CvWork({
    this.jobTitle = '',
    this.companyName = '',
    this.employmentType = '',
    this.isCurrent = false,
    this.startDate = '',
    this.endDate = '',
    this.description = '',
  });

  factory CvWork.fromJson(Map<String, dynamic> j) => CvWork(
        jobTitle: _str(j['job_title']),
        companyName: _str(j['company_name']),
        employmentType: _str(j['employment_type']),
        isCurrent: j['is_current'] == true,
        startDate: _str(j['start_date']),
        endDate: _str(j['end_date']),
        description: _str(j['description']),
      );
}

class CvEducation {
  String institutionName;
  String degree;
  String fieldOfStudy;
  bool isCurrent;
  String startDate;
  String endDate;
  String grade;
  String description;

  CvEducation({
    this.institutionName = '',
    this.degree = '',
    this.fieldOfStudy = '',
    this.isCurrent = false,
    this.startDate = '',
    this.endDate = '',
    this.grade = '',
    this.description = '',
  });

  factory CvEducation.fromJson(Map<String, dynamic> j) => CvEducation(
        institutionName: _str(j['institution_name']),
        degree: _str(j['degree']),
        fieldOfStudy: _str(j['field_of_study']),
        isCurrent: j['is_current'] == true,
        startDate: _str(j['start_date']),
        endDate: _str(j['end_date']),
        grade: _str(j['grade']),
        description: _str(j['description']),
      );
}

class CvSkill {
  String skillName;
  String proficiencyLevel;
  int? yearsOfExperience;
  String skillsCategory;

  CvSkill({
    this.skillName = '',
    this.proficiencyLevel = '',
    this.yearsOfExperience,
    this.skillsCategory = '',
  });

  factory CvSkill.fromJson(Map<String, dynamic> j) => CvSkill(
        skillName: _str(j['skill_name']),
        proficiencyLevel: _str(j['proficiency_level']),
        yearsOfExperience: _intOrNull(j['years_of_experience']),
        skillsCategory: _str(j['skills_category']),
      );
}

class CvProject {
  String projectName;
  String projectDescription;
  List<String> technologiesUsed;
  bool isOngoing;
  String startDate;
  String endDate;
  String projectUrl;
  String githubUrl;

  CvProject({
    this.projectName = '',
    this.projectDescription = '',
    List<String>? technologiesUsed,
    this.isOngoing = false,
    this.startDate = '',
    this.endDate = '',
    this.projectUrl = '',
    this.githubUrl = '',
  }) : technologiesUsed = technologiesUsed ?? [];

  factory CvProject.fromJson(Map<String, dynamic> j) => CvProject(
        projectName: _str(j['project_name']),
        projectDescription: _str(j['project_description']),
        technologiesUsed: _strList(j['technologies_used']),
        isOngoing: j['is_ongoing'] == true,
        startDate: _str(j['start_date']),
        endDate: _str(j['end_date']),
        projectUrl: _str(j['project_url']),
        githubUrl: _str(j['github_url']),
      );
}

class CvCertification {
  String certificationName;
  String issuingOrganization;
  String issuedDate;
  String expirationDate;
  bool doesNotExpire;
  String credentialUrl;

  CvCertification({
    this.certificationName = '',
    this.issuingOrganization = '',
    this.issuedDate = '',
    this.expirationDate = '',
    this.doesNotExpire = false,
    this.credentialUrl = '',
  });

  factory CvCertification.fromJson(Map<String, dynamic> j) => CvCertification(
        certificationName: _str(j['certification_name']),
        issuingOrganization: _str(j['issuing_organization']),
        issuedDate: _str(j['issued_date']),
        expirationDate: _str(j['expiration_date']),
        doesNotExpire: j['does_not_expire'] == true,
        credentialUrl: _str(j['credential_url']),
      );
}
