// GET /jobs/applications/{id}/ and /jobs/applications/{id}/screening-answers/

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

String _str(Object? v) => v is String ? v : '';

/// Django DecimalFields arrive as strings ("75.00"), so accept both.
double? _num(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

/// Keyword lists may arrive as a JSON list or a comma-separated string.
List<String> _strings(Object? v) {
  final List<Object?> raw = v is List
      ? v
      : v is String && v.trim().isNotEmpty
          ? v.split(',')
          : const [];
  return raw
      .map((e) => e?.toString().trim() ?? '')
      .where((s) => s.isNotEmpty)
      .toList();
}

class ApplicationDetailModel {
  final int id;
  final int? jobId;
  final String jobTitle;
  final String companyName;
  final String status;
  final DateTime? appliedAt;
  final String resumeUrl;
  final String resumeFilename;
  final String coverLetter;
  final double? atsMatchScore;
  final List<String> matchedKeywords;
  final List<String> missingKeywords;

  const ApplicationDetailModel({
    required this.id,
    this.jobId,
    required this.jobTitle,
    required this.companyName,
    required this.status,
    this.appliedAt,
    required this.resumeUrl,
    required this.resumeFilename,
    required this.coverLetter,
    this.atsMatchScore,
    required this.matchedKeywords,
    required this.missingKeywords,
  });

  factory ApplicationDetailModel.fromJson(Map<String, dynamic> json) =>
      ApplicationDetailModel(
        id: _num(json['id'])?.toInt() ?? 0,
        jobId: _num(json['job'])?.toInt(),
        jobTitle: _str(json['job_title']),
        companyName: _str(json['company_name']),
        status: _str(json['application_status']),
        appliedAt: _date(json['applied_date']),
        resumeUrl: _str(json['resume_url']).isNotEmpty
            ? _str(json['resume_url'])
            : _str(json['resume_file']),
        resumeFilename: _str(json['resume_filename']),
        coverLetter: _str(json['cover_letter']),
        atsMatchScore: _num(json['ats_match_score']),
        matchedKeywords: _strings(json['matched_keywords']),
        missingKeywords: _strings(json['missing_keywords']),
      );
}

class ScreeningAnswerModel {
  final String question;
  final String answer;

  const ScreeningAnswerModel({required this.question, required this.answer});

  /// The backend fills exactly one of the answer_* fields per question type.
  factory ScreeningAnswerModel.fromJson(Map<String, dynamic> json) {
    final choices = _strings(json['answer_choices']);
    final bool? yesNo = json['answer_boolean'] as bool?;
    final answer = _str(json['answer_text']).isNotEmpty
        ? _str(json['answer_text'])
        : _str(json['answer_choice']).isNotEmpty
            ? _str(json['answer_choice'])
            : choices.isNotEmpty
                ? choices.join(', ')
                : yesNo != null
                    ? (yesNo ? 'Yes' : 'No')
                    : '—';
    return ScreeningAnswerModel(
      question: _str(json['question_text']).isNotEmpty
          ? _str(json['question_text'])
          : 'Question ${json['question'] ?? ''}'.trim(),
      answer: answer,
    );
  }
}
