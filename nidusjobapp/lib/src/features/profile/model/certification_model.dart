class CertificationModel {
  final int certificationId;
  final String certificationName;
  final String issuingOrganization;
  final String issueDate;
  final bool doesNotExpire;
  final String? expirationDate;
  final String? credentialId;
  final String? credentialUrl;

  const CertificationModel({
    required this.certificationId,
    required this.certificationName,
    required this.issuingOrganization,
    required this.issueDate,
    required this.doesNotExpire,
    this.expirationDate,
    this.credentialId,
    this.credentialUrl,
  });

  factory CertificationModel.fromJson(Map<String, dynamic> json) =>
      CertificationModel(
        certificationId: json['certification_id'] as int,
        certificationName: json['certification_name'] as String,
        issuingOrganization: json['issuing_organization'] as String,
        issueDate: json['issue_date'] as String,
        doesNotExpire: json['does_not_expire'] as bool,
        expirationDate: json['expiration_date'] as String?,
        credentialId: json['credential_id'] as String?,
        credentialUrl: json['credential_url'] as String?,
      );
}
