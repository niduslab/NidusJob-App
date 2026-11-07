import 'package:nidusjob_mobile/src/features/resume/model/ats_report_model.dart';

class ResumeModel {
  final int id;
  final int slot;
  final String resumeFile;
  final String? originalFilename;
  // User-editable label stored as display_name on the backend.
  final String? customTitle;
  final bool isPrimary;
  final DateTime uploadedAt;
  /// pending | outdated | scored | unreadable | unsupported (same as web).
  final String atsStatus;
  final AtsReport? atsReport;

  const ResumeModel({
    required this.id,
    required this.slot,
    required this.resumeFile,
    this.originalFilename,
    this.customTitle,
    required this.isPrimary,
    required this.uploadedAt,
    this.atsStatus = 'pending',
    this.atsReport,
  });

  /// Only shown once scored with the current scorer version.
  int? get atsScore => atsStatus == 'scored'
      ? atsReport?.totalScore?.round()
      : null;

  /// pending/outdated need a (re)scan before a score can be shown.
  bool get needsAtsScan => atsStatus == 'pending' || atsStatus == 'outdated';

  bool get atsUnreadable =>
      atsStatus == 'unreadable' || atsStatus == 'unsupported';

  // Priority: customTitle → originalFilename → filename from URL
  String get displayName {
    if (customTitle != null && customTitle!.isNotEmpty) return customTitle!;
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

  ResumeModel copyWith({String? customTitle}) => ResumeModel(
        id: id,
        slot: slot,
        resumeFile: resumeFile,
        originalFilename: originalFilename,
        customTitle: customTitle ?? this.customTitle,
        isPrimary: isPrimary,
        uploadedAt: uploadedAt,
        atsStatus: atsStatus,
        atsReport: atsReport,
      );

  factory ResumeModel.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['uploaded_at'] ?? json['created_at']) as String?;
    final report = AtsReport.fromJson(json['ats_scores']);
    // Same resolution as web atsUi.statusOf().
    final status = json['ats_status'] as String? ??
        (report == null
            ? 'pending'
            : report.version < 2
                ? 'outdated'
                : (report.status.isNotEmpty ? report.status : 'scored'));
    return ResumeModel(
      id: json['id'] as int,
      slot: json['slot'] as int,
      resumeFile: json['resume_file'] as String,
      originalFilename: json['original_filename'] as String?,
      customTitle: json['display_name'] as String?,
      isPrimary: (json['is_primary'] as bool?) ?? false,
      uploadedAt:
          dateStr != null ? DateTime.parse(dateStr) : DateTime.now(),
      atsStatus: status,
      atsReport: report,
    );
  }
}
