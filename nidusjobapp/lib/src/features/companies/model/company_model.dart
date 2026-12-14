class CompanyModel {
  final int id;
  final String slug;
  final String name;
  final String? industry;
  final String? logoUrl;
  final String? size;
  final String? location;
  final String? websiteUrl;
  final int openPositions;
  final bool isVerified;
  bool isSaved;

  CompanyModel({
    required this.id,
    required this.slug,
    required this.name,
    this.industry,
    this.logoUrl,
    this.size,
    this.location,
    this.websiteUrl,
    this.openPositions = 0,
    this.isVerified = false,
    this.isSaved = false,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    // Some endpoints (e.g. saved companies) may send user_id instead of
    // company_id, or no slug. Same fallbacks as the web
    // (SavedCompaniesCard.tsx: company_slug || company_id || user_id).
    final id = (json['company_id'] as num?)?.toInt() ??
        (json['user_id'] as num?)?.toInt() ??
        (json['id'] as num?)?.toInt() ??
        0;
    final slug = json['company_slug'] as String?;
    return CompanyModel(
      id: id,
      slug: (slug != null && slug.isNotEmpty) ? slug : id.toString(),
      name: json['company_name'] as String? ??
          json['display_name'] as String? ??
          '',
      industry: json['industry'] as String?,
      logoUrl: json['company_logo'] as String?,
      size: json['company_size'] as String?,
      location: json['location'] as String?,
      websiteUrl: json['company_url'] as String?,
      openPositions: json['open_positions'] as int? ?? 0,
      isVerified: json['is_verified'] as bool? ?? false,
      isSaved: json['is_saved'] as bool? ?? false,
    );
  }
}

class CompanyProfile extends CompanyModel {
  final String? coverImageUrl;
  final String? description;
  final String? email;
  final String? phone;
  final int? founded;
  final String? mission;
  final List<String> benefitsList;
  final String? applicantInstructions;
  final String? majorAchievements;
  final String? memberships;
  final String? headquartersLocation;
  final String? companyType;
  final int followersCount;
  final bool isFollowing;
  final String? linkedinUrl;
  final String? facebookUrl;
  final String? twitterUrl;
  final HrContact? hrContact;
  final HrContact? ownerContact;

  CompanyProfile({
    required super.id,
    required super.slug,
    required super.name,
    super.industry,
    super.logoUrl,
    super.size,
    super.location,
    super.websiteUrl,
    super.openPositions,
    super.isVerified,
    super.isSaved,
    this.coverImageUrl,
    this.description,
    this.email,
    this.phone,
    this.founded,
    this.mission,
    this.benefitsList = const [],
    this.applicantInstructions,
    this.majorAchievements,
    this.memberships,
    this.headquartersLocation,
    this.companyType,
    this.followersCount = 0,
    this.isFollowing = false,
    this.linkedinUrl,
    this.facebookUrl,
    this.twitterUrl,
    this.hrContact,
    this.ownerContact,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    final socialUrls = json['social_urls'] as Map<String, dynamic>?;
    final benefits = json['benefits_list'];
    final List<String> benefitsList;
    if (benefits is List) {
      benefitsList = benefits.cast<String>();
    } else if (json['benefits'] is String &&
        (json['benefits'] as String).isNotEmpty) {
      benefitsList = (json['benefits'] as String)
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    } else {
      benefitsList = const [];
    }

    // The API sends flat `hr_contact_*` / `owner_contact_*` fields (like the
    // web reads them); a contact shows only when the company made it public.
    // Older nested `hr_contact` / `owner_contact` objects still work.
    final hrContact = HrContact.flat(json, 'hr_contact') ??
        (json['hr_contact'] is Map
            ? HrContact.fromJson(json['hr_contact'] as Map<String, dynamic>)
            : null);
    final ownerContact = HrContact.flat(json, 'owner_contact') ??
        (json['owner_contact'] is Map
            ? HrContact.fromJson(json['owner_contact'] as Map<String, dynamic>)
            : null);

    return CompanyProfile(
      id: json['company_id'] as int,
      slug: json['company_slug'] as String,
      name: json['company_name'] as String? ?? '',
      industry: json['industry'] as String?,
      logoUrl: json['company_logo'] as String?,
      size: json['company_size'] as String?,
      location: json['location'] as String?,
      websiteUrl: json['company_url'] as String?,
      openPositions: json['open_positions'] as int? ?? 0,
      isVerified: json['is_verified'] as bool? ?? false,
      isSaved: json['is_saved'] as bool? ?? false,
      coverImageUrl: json['company_cover_image'] as String?,
      description: json['company_description'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      founded: json['founded'] is int
          ? json['founded'] as int
          : int.tryParse(json['founded']?.toString() ?? ''),
      mission: json['mission'] as String?,
      benefitsList: benefitsList,
      applicantInstructions: json['applicant_instructions'] as String?,
      majorAchievements: json['major_achievements'] as String?,
      memberships: json['memberships'] as String?,
      headquartersLocation: json['headquarters_location'] as String?,
      companyType: json['company_type'] as String?,
      followersCount: json['followers_count'] as int? ?? 0,
      isFollowing: json['is_following'] as bool? ?? false,
      linkedinUrl: socialUrls?['linkedin'] as String?,
      facebookUrl: socialUrls?['facebook'] as String?,
      twitterUrl: socialUrls?['twitter'] as String?,
      hrContact: hrContact,
      ownerContact: ownerContact,
    );
  }

  String get industryDisplay {
    if (industry == null) return '';
    return industry!
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}

class HrContact {
  final String? name;
  final String? email;
  final String? phone;
  final String? address;

  const HrContact({this.name, this.email, this.phone, this.address});

  /// From `{prefix}_name`, `_email`, `_phone`, `_is_public`; null when the
  /// fields are absent, not public, or nameless (web: CompanyContactTab).
  static HrContact? flat(Map<String, dynamic> json, String prefix) {
    String? str(String k) {
      final v = json['${prefix}_$k'];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final name = str('name');
    if (json['${prefix}_is_public'] != true || name == null) return null;
    return HrContact(name: name, email: str('email'), phone: str('phone'));
  }

  bool get hasWayToReach => email != null || phone != null;

  factory HrContact.fromJson(Map<String, dynamic> json) {
    return HrContact(
      name: json['name'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
    );
  }
}
