class ScreeningQuestion {
  final int id;
  final String questionText;
  final String questionType; // text | yes_no | multiple_choice | checkbox
  final bool isRequired;
  final List<String> multipleChoiceOptions;
  final int order;

  const ScreeningQuestion({
    required this.id,
    required this.questionText,
    required this.questionType,
    required this.isRequired,
    required this.multipleChoiceOptions,
    required this.order,
  });

  factory ScreeningQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['multiple_choice_options'];
    final options = rawOptions is List
        ? rawOptions.cast<String>()
        : <String>[];
    return ScreeningQuestion(
      id: json['id'] as int,
      questionText: json['question_text'] as String? ?? '',
      questionType: json['question_type'] as String? ?? 'text',
      isRequired: json['is_required'] as bool? ?? false,
      multipleChoiceOptions: options,
      order: json['order'] as int? ?? 0,
    );
  }
}
