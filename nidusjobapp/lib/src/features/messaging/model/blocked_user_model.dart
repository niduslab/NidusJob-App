/// One entry of `GET /auth/blocks/`.
class BlockedUserModel {
  final int userId;
  final String fullName;
  final String userType;
  final DateTime? blockedAt;

  const BlockedUserModel({
    required this.userId,
    required this.fullName,
    required this.userType,
    this.blockedAt,
  });

  factory BlockedUserModel.fromJson(Map<String, dynamic> json) =>
      BlockedUserModel(
        userId: (json['user_id'] as int?) ?? 0,
        fullName: (json['user_full_name'] as String?) ?? '',
        userType: (json['user_type'] as String?) ?? '',
        blockedAt: DateTime.tryParse((json['blocked_at'] as String?) ?? ''),
      );

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }
}
