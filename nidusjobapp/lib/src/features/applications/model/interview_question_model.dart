class InterviewQuestion {
  final int number;
  final String question;
  final String answer;

  const InterviewQuestion({
    required this.number,
    required this.question,
    required this.answer,
  });

  factory InterviewQuestion.fromJson(Map<String, dynamic> json) =>
      InterviewQuestion(
        number: json['number'] as int? ?? 0,
        question: json['question'] as String? ?? '',
        answer: json['answer'] as String? ?? '',
      );
}

class SmartGuideResult {
  final List<InterviewQuestion> questions;
  final bool fromCache;

  const SmartGuideResult({required this.questions, required this.fromCache});
}
