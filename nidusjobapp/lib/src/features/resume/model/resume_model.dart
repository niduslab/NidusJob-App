class ResumeModel {
  final int id;
  final int slot;
  final String resumeFile;
  final String? originalFilename;
  final bool isPrimary;
  final DateTime uploadedAt;
  final int? atsScore;

  const ResumeModel({
    required this.id,
    required this.slot,
    required this.resumeFile,
    this.originalFilename,
    required this.isPrimary,
    required this.uploadedAt,
    this.atsScore,
  });

  String get displayName {
    if (originalFilename != null && originalFilename!.isNotEmpty) {
      return originalFilename!;
    }
    final parts = resumeFile.split('/');
    return parts.isNotEmpty ? parts.last : 'resume.pdf';
  }

  String get fileExtension {
    final name = (originalFilename ?? resumeFile).toLowerCase();
    final i = name.lastIndexOf('.');
    if (i == -1 || i == name.length - 1) return '';
    return name.substring(i + 1).split('?').first;
  }

  factory ResumeModel.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['uploaded_at'] ?? json['created_at']) as String?;
    final ats = json['ats_scores'] as Map<String, dynamic>?;
    final pct = ats?['percentage'] ?? ats?['total_score'];
    return ResumeModel(
      id: json['id'] as int,
      slot: json['slot'] as int,
      resumeFile: json['resume_file'] as String,
      originalFilename: json['original_filename'] as String?,
      isPrimary: (json['is_primary'] as bool?) ?? false,
      uploadedAt:
          dateStr != null ? DateTime.parse(dateStr) : DateTime.now(),
      atsScore: pct is num ? pct.round() : null,
    );
  }
}
