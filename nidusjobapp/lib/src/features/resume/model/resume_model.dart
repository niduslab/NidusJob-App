class ResumeModel {
  final int id;
  final int slot;
  final String resumeFile;
  final String? originalFilename;
  final bool isPrimary;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ResumeModel({
    required this.id,
    required this.slot,
    required this.resumeFile,
    this.originalFilename,
    required this.isPrimary,
    required this.createdAt,
    this.updatedAt,
  });

  String get displayName {
    if (originalFilename != null && originalFilename!.isNotEmpty) {
      return originalFilename!;
    }
    final parts = resumeFile.split('/');
    return parts.isNotEmpty ? parts.last : 'resume.pdf';
  }

  factory ResumeModel.fromJson(Map<String, dynamic> json) => ResumeModel(
        id: json['id'] as int,
        slot: json['slot'] as int,
        resumeFile: json['resume_file'] as String,
        originalFilename: json['original_filename'] as String?,
        isPrimary: (json['is_primary'] as bool?) ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : null,
      );
}
