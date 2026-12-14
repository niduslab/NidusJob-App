class JobModel {
  final String id;
  final String? jobSlug; // used to fetch single job detail
  final String title;
  final String company;
  final int? companyId;
  final String? companySlug;
  final String? companyLogoUrl;
  final String location;
  final String? workType; // "On-site" | "Remote" | "Hybrid"
  final String jobType; // "Full-time" | "Internship" | "Part-time" | "Contract"
  final String? experienceLevel;
  final int? salaryMin;
  final int? salaryMax;
  final String? salaryCurrency;
  final String? salaryPeriod;
  final String description; // plain text, HTML stripped — used for previews
  final String? rawDescription; // original HTML from job_description (detail API only)
  final List<String> skills;
  final List<String> educationFields;
  final String? categoryName;
  final DateTime postedAt;
  final int? matchPercent;
  final int? applicantCount;
  final String? badgeText;
  final Map<String, double>? scoreBreakdown;
  final int? numberOfPositions;
  final DateTime? applicationDeadline;
  final int? daysUntilDeadline;
  bool isSaved;
  bool isApplied;
  bool isAcceptingApplications;
  final bool isExternalApplication;
  final String? externalApplicationUrl;
  final String? externalApplicationEmail;

  JobModel({
    required this.id,
    this.jobSlug,
    required this.title,
    required this.company,
    this.companyId,
    this.companySlug,
    this.companyLogoUrl,
    required this.location,
    this.workType,
    required this.jobType,
    this.experienceLevel,
    this.salaryMin,
    this.salaryMax,
    this.salaryCurrency,
    this.salaryPeriod,
    required this.description,
    this.rawDescription,
    this.skills = const [],
    this.educationFields = const [],
    this.categoryName,
    required this.postedAt,
    this.matchPercent,
    this.applicantCount,
    this.badgeText,
    this.scoreBreakdown,
    this.numberOfPositions,
    this.applicationDeadline,
    this.daysUntilDeadline,
    this.isSaved = false,
    this.isApplied = false,
    this.isAcceptingApplications = true,
    this.isExternalApplication = false,
    this.externalApplicationUrl,
    this.externalApplicationEmail,
  });

  String get salaryDisplay {
    if (salaryMin == null && salaryMax == null) return 'Salary not disclosed';
    final symbol = salaryCurrency == 'USD' ? '\$' : (salaryCurrency ?? '\$');
    final period = salaryPeriod ?? 'month';
    String fmt(int v) {
      if (v >= 1000) {
        final k = v / 1000;
        return '$symbol${k == k.truncateToDouble() ? k.toInt() : k.toStringAsFixed(1)}k';
      }
      return '$symbol$v';
    }

    if (salaryMin != null && salaryMax != null) {
      return '${fmt(salaryMin!)} – ${fmt(salaryMax!)} / $period';
    }
    if (salaryMin != null) return '${fmt(salaryMin!)}+ / $period';
    return 'Up to ${fmt(salaryMax!)} / $period';
  }

  String get postedTimeAgo {
    final diff = DateTime.now().difference(postedAt);
    if (diff.inDays >= 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays >= 7) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    return 'Just now';
  }

  // ── fromRecommendation ─────────────────────────────────────────────────────
  // Parses the shape returned by POST /ai/jobs/recommend-for-profile/
  factory JobModel.fromRecommendation(
    Map<String, dynamic> json, {
    required String mediaBaseUrl,
  }) {
    final rawLogo = json['company_logo'] as String?;
    final logoUrl = (rawLogo != null && rawLogo.isNotEmpty)
        ? (rawLogo.startsWith('http') ? rawLogo : '$mediaBaseUrl$rawLogo')
        : null;

    final city = json['city'] as String? ?? '';
    final country = json['country'] as String? ?? '';
    final displayLocation =
        [city, country].where((s) => s.isNotEmpty).join(', ');

    final contractType = json['contract_type'] as String? ?? '';
    final jobType = _mapContractType(contractType);

    final rawLocation = json['location'] as String? ?? '';
    final workType = _mapWorkType(rawLocation);

    final expMin = json['experience_min'] as int? ?? 0;
    final expMax = json['experience_max'] as int? ?? 0;
    final experienceLevel = _buildExperienceLevel(expMin, expMax);

    final matchScore = (json['match_score'] as num?)?.toDouble() ?? 0;
    final matchPercent = matchScore.round().clamp(0, 100);

    final postedDate =
        DateTime.tryParse(json['posted_date'] as String? ?? '') ??
            DateTime.now();
    final daysAgo = DateTime.now().difference(postedDate).inDays;
    final badgeText =
        matchScore >= 85 ? 'Hot' : daysAgo <= 3 ? 'New' : null;

    final rawBreakdown = json['score_breakdown'] as Map<String, dynamic>?;
    final scoreBreakdown = rawBreakdown != null
        ? {
            'skills_score':
                (rawBreakdown['skills_score'] as num?)?.toDouble() ?? 0,
            'education_score':
                (rawBreakdown['education_score'] as num?)?.toDouble() ?? 0,
            'experience_score':
                (rawBreakdown['experience_score'] as num?)?.toDouble() ?? 0,
          }
        : null;

    final rawSkills = json['required_skills'] as List<dynamic>?;
    final skills = rawSkills
            ?.map((s) => (s as String).trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    final rawEdu = json['education_fields'] as List<dynamic>?;
    final educationFields =
        rawEdu?.map((s) => (s as String).trim()).where((s) => s.isNotEmpty).toList() ?? [];

    final rawInstructions = json['special_instructions'] as String?;
    final description =
        rawInstructions != null ? _stripHtml(rawInstructions) : '';

    final jobId = json['job_id'].toString();
    final slug = _buildSlug(
      json['job_title'] as String? ?? '',
      city.isNotEmpty ? city : (country.isNotEmpty ? country : rawLocation),
      jobId,
    );

    // This endpoint does not return `is_external_application` — derive it
    // from `application_method` (same field the detail/search endpoints use).
    final appMethod = json['application_method'] as String?;
    final isExternal = appMethod == 'external' ||
        appMethod == 'external_email' ||
        (json['is_external_application'] as bool? ?? false);

    return JobModel(
      id: jobId,
      jobSlug: slug,
      title: json['job_title'] as String? ?? '',
      company: json['company_name'] as String? ?? '',
      companyId: json['company_id'] as int?,
      companySlug: json['company_slug'] as String?,
      companyLogoUrl: logoUrl,
      location: displayLocation,
      workType: workType,
      jobType: jobType,
      experienceLevel: experienceLevel,
      description: description,
      skills: skills,
      educationFields: educationFields,
      postedAt: postedDate,
      matchPercent: matchPercent,
      applicantCount: json['total_applications'] as int?,
      badgeText: badgeText,
      scoreBreakdown: scoreBreakdown,
      isExternalApplication: isExternal,
      externalApplicationUrl: json['external_application_url'] as String?,
      externalApplicationEmail: json['external_application_email'] as String?,
    );
  }

  // ── fromDetail ─────────────────────────────────────────────────────────────
  // Parses the shape returned by GET /jobs/posts/{slug}/
  factory JobModel.fromDetail(
    Map<String, dynamic> json, {
    required String mediaBaseUrl,
  }) {
    final rawLogo = json['company_logo'] as String?;
    final logoUrl = (rawLogo != null && rawLogo.isNotEmpty)
        ? (rawLogo.startsWith('http') ? rawLogo : '$mediaBaseUrl$rawLogo')
        : null;

    final city = json['city'] as String? ?? '';
    final country = json['country'] as String? ?? '';
    final displayLocation =
        [city, country].where((s) => s.isNotEmpty).join(', ');

    final contractType = json['contract_type'] as String? ?? '';
    final jobType = _mapContractType(contractType);

    final rawLocation = json['location'] as String? ?? '';
    final workType = _mapWorkType(rawLocation);

    final expMin = json['experience_min'] as int? ?? 0;
    final expMax = json['experience_max'] as int? ?? 0;
    final experienceLevel = _buildExperienceLevel(expMin, expMax);

    // Salary: API returns "0.00" as string — treat 0 as not disclosed
    final salaryMinRaw =
        double.tryParse(json['salary_min']?.toString() ?? '0') ?? 0;
    final salaryMaxRaw =
        double.tryParse(json['salary_max']?.toString() ?? '0') ?? 0;
    final salaryMin = salaryMinRaw > 0 ? salaryMinRaw.round() : null;
    final salaryMax = salaryMaxRaw > 0 ? salaryMaxRaw.round() : null;

    final rawSkills = json['required_skills'] as List<dynamic>?;
    final skills = rawSkills
            ?.map((s) => (s as String).trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    final rawEdu = json['education_fields'] as List<dynamic>?;
    final educationFields =
        rawEdu?.map((s) => (s as String).trim()).where((s) => s.isNotEmpty).toList() ?? [];

    final rawDesc = json['job_description'] as String?;
    final description = rawDesc != null ? _stripHtml(rawDesc) : '';

    final postedDate =
        DateTime.tryParse(json['posted_date'] as String? ?? '') ??
            DateTime.now();

    final rawDeadline = json['application_deadline'] as String?;
    final applicationDeadline =
        rawDeadline != null ? DateTime.tryParse(rawDeadline) : null;

    return JobModel(
      id: json['id'].toString(),
      jobSlug: json['job_slug'] as String?,
      title: json['job_title'] as String? ?? '',
      company: json['company_name'] as String? ?? '',
      companyId: json['company_id'] as int?,
      companySlug: json['company_slug'] as String?,
      companyLogoUrl: logoUrl,
      location: displayLocation,
      workType: workType,
      jobType: jobType,
      experienceLevel: experienceLevel,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      salaryCurrency: salaryMin != null || salaryMax != null
          ? (json['salary_currency'] as String?)
          : null,
      description: description,
      rawDescription: rawDesc,
      skills: skills,
      educationFields: educationFields,
      categoryName: json['category_name'] as String?,
      postedAt: postedDate,
      applicantCount: json['total_applications'] as int?,
      numberOfPositions: json['number_of_positions'] as int?,
      applicationDeadline: applicationDeadline,
      daysUntilDeadline: json['days_until_deadline'] as int?,
      isSaved: (json['is_saved'] as bool?) ?? false,
      isApplied: (json['is_applied'] as bool?) ?? false,
      isAcceptingApplications:
          (json['is_accepting_applications'] as bool?) ?? true,
      isExternalApplication: json['is_external_application'] as bool? ?? false,
      externalApplicationUrl: json['external_application_url'] as String?,
      externalApplicationEmail: json['external_application_email'] as String?,
    );
  }

  // ── fromSearch ─────────────────────────────────────────────────────────────
  // Parses the shape returned by POST /ai/search/jobs/
  factory JobModel.fromSearch(Map<String, dynamic> json) {
    final rawLogo = json['company_logo'] as String?;
    final logoUrl =
        (rawLogo != null && rawLogo.isNotEmpty) ? rawLogo : null;

    final rawSkills = json['required_skills'] as List<dynamic>?;
    final skills = rawSkills
            ?.map((s) => (s as String).trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    final rawEdu = json['education_fields'] as List<dynamic>?;
    final educationFields = rawEdu
            ?.map((s) => (s as String).trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    // Prefer the full description; older responses only had the
    // special instructions.
    final rawDesc = (json['job_description'] as String?)?.trim().isNotEmpty ==
            true
        ? json['job_description'] as String
        : json['special_instructions'] as String?;
    final description = rawDesc != null ? _stripHtml(rawDesc) : '';

    // Same fields as GET /jobs/posts/ (web SearchJob): city / country,
    // `location` = work mode, contract type, salary.
    final city = json['city'] as String? ?? '';
    final country = json['country'] as String? ?? '';
    final displayLocation =
        [city, country].where((s) => s.isNotEmpty).join(', ');
    final rawWorkType = json['location'] as String? ?? '';
    final contractType = (json['contract_type'] as String?) ??
        (json['job_type'] as String?) ??
        '';
    final salaryMinRaw =
        double.tryParse(json['salary_min']?.toString() ?? '0') ?? 0;
    final salaryMaxRaw =
        double.tryParse(json['salary_max']?.toString() ?? '0') ?? 0;
    final salaryMin = salaryMinRaw > 0 ? salaryMinRaw.round() : null;
    final salaryMax = salaryMaxRaw > 0 ? salaryMaxRaw.round() : null;
    final rawDeadline = json['application_deadline'] as String?;

    final postedDate =
        DateTime.tryParse(json['posted_date'] as String? ?? '') ??
            DateTime.now();
    final daysAgo = DateTime.now().difference(postedDate).inDays;
    final isBoosted = json['is_boosted'] as bool? ?? false;
    final badgeText = isBoosted ? 'Boosted' : daysAgo <= 3 ? 'New' : null;

    final appMethod = json['application_method'] as String?;
    return JobModel(
      id: json['job_id'].toString(),
      jobSlug: json['job_slug'] as String?,
      title: json['job_title'] as String? ?? '',
      company: json['company_name'] as String? ?? '',
      companyId: (json['company_id'] as num?)?.toInt(),
      companySlug: json['company_slug'] as String?,
      companyLogoUrl: logoUrl,
      location: displayLocation,
      workType: rawWorkType.isEmpty ? null : _mapWorkType(rawWorkType),
      jobType: _mapContractType(contractType),
      description: description,
      rawDescription: rawDesc,
      skills: skills,
      educationFields: educationFields,
      categoryName: json['category_name'] as String?,
      postedAt: postedDate,
      numberOfPositions: json['number_of_positions'] as int?,
      applicationDeadline:
          rawDeadline != null ? DateTime.tryParse(rawDeadline) : null,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      salaryCurrency: salaryMin != null || salaryMax != null
          ? (json['salary_currency'] as String?)
          : null,
      badgeText: badgeText,
      isSaved: json['is_saved'] as bool? ?? false,
      isApplied: json['is_applied'] as bool? ?? false,
      isAcceptingApplications: appMethod != 'closed',
      isExternalApplication: appMethod == 'external' ||
          appMethod == 'external_email' ||
          (json['is_external_application'] as bool? ?? false),
      externalApplicationUrl: json['external_application_url'] as String?,
      externalApplicationEmail: json['external_application_email'] as String?,
    );
  }

  // ── fromSavedJob ───────────────────────────────────────────────────────────
  // Parses the shape returned by GET /auth/profile/saved-jobs/
  // Note: this endpoint does not return company_logo, so companyLogoUrl is null.
  factory JobModel.fromSavedJob(Map<String, dynamic> json) {
    final city = json['city'] as String? ?? '';
    final country = json['country'] as String? ?? '';
    final displayLocation =
        [city, country].where((s) => s.isNotEmpty).join(', ');
    final contractType = json['contract_type'] as String? ?? '';
    final jobType = _mapContractType(contractType);
    final rawWorkType = json['location'] as String? ?? '';
    final workType = _mapWorkType(rawWorkType);
    final salaryMinRaw =
        double.tryParse(json['salary_min']?.toString() ?? '0') ?? 0;
    final salaryMaxRaw =
        double.tryParse(json['salary_max']?.toString() ?? '0') ?? 0;
    final salaryMin = salaryMinRaw > 0 ? salaryMinRaw.round() : null;
    final salaryMax = salaryMaxRaw > 0 ? salaryMaxRaw.round() : null;
    final rawSkills = json['required_skills'] as List<dynamic>?;
    final skills = rawSkills
            ?.map((s) => (s as String).trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];
    final rawEdu = json['education_fields'] as List<dynamic>?;
    final educationFields = rawEdu
            ?.map((s) => (s as String).trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];
    final rawDesc = json['job_description'] as String?;
    final description = rawDesc != null ? _stripHtml(rawDesc) : '';
    final postedDate =
        DateTime.tryParse(json['posted_date'] as String? ?? '') ??
            DateTime.now();
    final rawDeadline = json['application_deadline'] as String?;
    final applicationDeadline =
        rawDeadline != null ? DateTime.tryParse(rawDeadline) : null;
    final isBoosted = json['is_boosted'] as bool? ?? false;
    final daysAgo = DateTime.now().difference(postedDate).inDays;
    final badgeText =
        isBoosted ? 'Boosted' : daysAgo <= 3 ? 'New' : null;

    return JobModel(
      id: json['id'].toString(),
      jobSlug: json['job_slug'] as String?,
      title: json['job_title'] as String? ?? '',
      company: json['company_name'] as String? ?? '',
      companyId: (json['company_id'] as num?)?.toInt(),
      companySlug: json['company_slug'] as String?,
      companyLogoUrl: null,
      location: displayLocation,
      workType: workType,
      jobType: jobType,
      description: description,
      rawDescription: rawDesc,
      skills: skills,
      educationFields: educationFields,
      categoryName: json['category_name'] as String?,
      postedAt: postedDate,
      applicantCount: json['total_applications'] as int?,
      numberOfPositions: json['number_of_positions'] as int?,
      applicationDeadline: applicationDeadline,
      daysUntilDeadline: json['days_until_deadline'] as int?,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      salaryCurrency: salaryMin != null || salaryMax != null
          ? (json['salary_currency'] as String?)
          : null,
      badgeText: badgeText,
      isSaved: json['is_saved'] as bool? ?? true,
      isApplied: json['is_applied'] as bool? ?? false,
      isAcceptingApplications:
          json['is_accepting_applications'] as bool? ?? true,
      isExternalApplication: json['is_external_application'] as bool? ?? false,
      externalApplicationUrl: json['external_application_url'] as String?,
      externalApplicationEmail: json['external_application_email'] as String?,
    );
  }

  // Legacy factory kept for any future generic job endpoints
  factory JobModel.fromJson(Map<String, dynamic> json) {
    final company = json['company'] as Map<String, dynamic>? ?? {};
    return JobModel(
      id: json['id'].toString(),
      title: json['title'] as String,
      company: company['name'] as String? ??
          json['company_name'] as String? ?? '',
      companyLogoUrl: company['logo_url'] as String? ??
          json['company_logo_url'] as String?,
      location: json['location'] as String? ?? '',
      workType: json['work_type'] != null
          ? _mapWorkType(json['work_type'] as String)
          : null,
      jobType: _mapContractType(json['job_type'] as String? ?? 'full_time'),
      experienceLevel: json['experience_level'] as String?,
      salaryMin: json['salary_min'] as int?,
      salaryMax: json['salary_max'] as int?,
      salaryCurrency: json['salary_currency'] as String?,
      salaryPeriod: json['salary_period'] as String?,
      description: json['description'] as String? ?? '',
      skills: (json['skills'] as List<dynamic>?)?.cast<String>() ?? [],
      postedAt: DateTime.parse(json['posted_at'] as String),
      matchPercent: json['match_percent'] as int?,
      applicantCount: json['applicant_count'] as int?,
      badgeText: json['badge'] as String?,
      isSaved: (json['is_saved'] as bool?) ?? false,
      isExternalApplication: json['is_external_application'] as bool? ?? false,
      externalApplicationUrl: json['external_application_url'] as String?,
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  static String _mapContractType(String raw) => switch (raw.toLowerCase()) {
        'full_time' || 'full-time' || 'fulltime' => 'Full-time',
        'part_time' || 'part-time' || 'parttime' => 'Part-time',
        'internship' => 'Internship',
        'contract' => 'Contract',
        'freelance' => 'Freelance',
        'temporary' => 'Temporary',
        _ => raw.isNotEmpty ? _toTitleCase(raw) : 'Full-time',
      };

  static String _mapWorkType(String raw) => switch (raw.toLowerCase()) {
        'onsite' || 'on_site' || 'on-site' => 'On-site',
        'remote' => 'Remote',
        'hybrid' => 'Hybrid',
        'in_person' || 'in-person' => 'In Person',
        _ => raw.isNotEmpty ? _toTitleCase(raw) : 'On-site',
      };

  static String _toTitleCase(String raw) => raw
      .replaceAll('_', ' ')
      .replaceAll('-', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');

  static String _buildExperienceLevel(int min, int max) {
    if (min == 0 && max == 0) return 'Entry Level';
    if (min == 0) return '0–$max Years';
    if (min == max) return '$min Years';
    return '$min–$max Years';
  }

  // Mirrors backend JobPost._slug_base(): slugify("$title-$location")[:180]-$id
  // Combining title+location BEFORE slugifying (rather than slugifying each
  // part separately) matters so consecutive hyphens/whitespace collapse the
  // same way Django's slugify does — otherwise the slug this builds won't
  // match the job's real slug and GET /jobs/posts/{slug}/ 404s.
  static String _buildSlug(String title, String location, String id) {
    final raw = [title, location].where((s) => s.isNotEmpty).join('-');
    var base = _slugify(raw);
    if (base.length > 180) base = base.substring(0, 180);
    if (base.isEmpty) base = 'job';
    return '$base-$id';
  }

  // Mirrors Django's django.utils.text.slugify (ascii path):
  // lowercase, strip chars that aren't word chars/whitespace/hyphen,
  // collapse whitespace/hyphen runs to a single hyphen, trim edges.
  static String _slugify(String s) {
    var v = s.toLowerCase();
    v = v.replaceAll(RegExp(r'[^a-z0-9\s_-]'), '');
    v = v.replaceAll(RegExp(r'[-\s]+'), '-');
    v = v.replaceAll(RegExp(r'^[-_]+|[-_]+$'), '');
    return v;
  }

  static String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
