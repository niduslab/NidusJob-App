import 'dart:convert';

class UserModel {
  final int id;
  final String slug;
  final String email;
  final String userType;
  final String displayName;
  final String? fullName;
  final String? companyName;
  final String? phoneNumber;
  final bool isActive;
  final bool isEmailVerified;

  const UserModel({
    required this.id,
    required this.slug,
    required this.email,
    required this.userType,
    required this.displayName,
    this.fullName,
    this.companyName,
    this.phoneNumber,
    required this.isActive,
    required this.isEmailVerified,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as int,
    slug: json['slug'] as String,
    email: json['email'] as String,
    userType: json['user_type'] as String,
    displayName: (json['display_name'] as String?) ?? '',
    fullName: json['full_name'] as String?,
    companyName: json['company_name'] as String?,
    phoneNumber: json['phone_number'] as String?,
    isActive: (json['is_active'] as bool?) ?? false,
    isEmailVerified: (json['is_email_verified'] as bool?) ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'slug': slug,
    'email': email,
    'user_type': userType,
    'display_name': displayName,
    'full_name': fullName,
    'company_name': companyName,
    'phone_number': phoneNumber,
    'is_active': isActive,
    'is_email_verified': isEmailVerified,
  };

  String encode() => jsonEncode(toJson());

  static UserModel decode(String source) =>
      UserModel.fromJson(jsonDecode(source) as Map<String, dynamic>);

  bool get isEmployer => userType == 'employer';
  bool get isJobSeeker => userType == 'job_seeker';

  String get name =>
      isEmployer ? (companyName ?? displayName) : (fullName ?? displayName);
}
