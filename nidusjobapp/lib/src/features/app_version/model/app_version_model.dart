class AppVersionModel {
  final String currentVersion;
  final String latestVersion;
  final String minSupportedVersion;
  final bool updateRequired;
  final bool updateAvailable;
  final String updateMessage;
  final String storeUrl;
  final bool isMaintenance;
  final String maintenanceMessage;

  const AppVersionModel({
    required this.currentVersion,
    required this.latestVersion,
    required this.minSupportedVersion,
    required this.updateRequired,
    required this.updateAvailable,
    required this.updateMessage,
    required this.storeUrl,
    required this.isMaintenance,
    required this.maintenanceMessage,
  });

  factory AppVersionModel.fromJson(Map<String, dynamic> json) {
    return AppVersionModel(
      currentVersion: json['current_version'] as String? ?? '',
      latestVersion: json['latest_version'] as String? ?? '',
      minSupportedVersion: json['min_supported_version'] as String? ?? '',
      updateRequired: json['update_required'] as bool? ?? false,
      updateAvailable: json['update_available'] as bool? ?? false,
      updateMessage: json['update_message'] as String? ?? '',
      storeUrl: json['store_url'] as String? ?? '',
      isMaintenance: json['is_maintenance'] as bool? ?? false,
      maintenanceMessage: json['maintenance_message'] as String? ?? '',
    );
  }
}
