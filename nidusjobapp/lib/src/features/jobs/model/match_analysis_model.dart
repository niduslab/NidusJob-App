class MatchAnalysisModel {
  final int matchScore;
  final String matchLevel;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> missingSkills;
  final String recommendations;

  const MatchAnalysisModel({
    required this.matchScore,
    required this.matchLevel,
    required this.strengths,
    required this.weaknesses,
    required this.missingSkills,
    required this.recommendations,
  });

  factory MatchAnalysisModel.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic v) {
      if (v == null) return const [];
      if (v is List) return v.map((e) => e.toString()).toList();
      return const [];
    }

    return MatchAnalysisModel(
      matchScore: (json['match_score'] as num?)?.toInt() ?? 0,
      matchLevel: json['match_level'] as String? ?? '',
      strengths: strList(json['strengths']),
      weaknesses: strList(json['weaknesses']),
      missingSkills: strList(json['missing_skills']),
      recommendations: json['recommendations'] as String? ?? '',
    );
  }
}
