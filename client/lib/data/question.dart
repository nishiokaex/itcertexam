import 'json_fields.dart';
import 'localized_text.dart';

enum QuestionType {
  single,
  multiple;

  static QuestionType fromJson(JsonMap json) {
    final name = readField<String>(json, 'type');
    for (final type in values) {
      if (type.name == name) return type;
    }
    throw FormatException('Unknown "type": $name');
  }
}

/// questions.json の問題一覧。
List<Question> questionsFromJson(JsonMap json) {
  checkSchemaVersion(json);
  return [
    for (final question in readList<JsonMap>(json, 'questions'))
      Question.fromJson(question),
  ];
}

class Question {
  const Question({
    required this.id,
    required this.sectionId,
    required this.type,
    required this.question,
    required this.choices,
    required this.answerIds,
    required this.explanation,
    required this.references,
  });

  factory Question.fromJson(JsonMap json) => Question(
    id: readField<String>(json, 'id'),
    sectionId: readField<String>(json, 'sectionId'),
    type: QuestionType.fromJson(json),
    question: LocalizedText.fromJson(json, 'question'),
    choices: [
      for (final choice in readList<JsonMap>(json, 'choices'))
        Choice.fromJson(choice),
    ],
    answerIds: readList<String>(json, 'answerIds'),
    explanation: LocalizedText.fromJson(json, 'explanation'),
    references: readList<String>(json, 'references'),
  );

  final String id;
  final String sectionId;
  final QuestionType type;
  final LocalizedText question;
  final List<Choice> choices;
  final List<String> answerIds;
  final LocalizedText explanation;
  final List<String> references;
}

class Choice {
  const Choice({
    required this.id,
    required this.text,
    required this.explanation,
  });

  factory Choice.fromJson(JsonMap json) => Choice(
    id: readField<String>(json, 'id'),
    text: LocalizedText.fromJson(json, 'text'),
    explanation: LocalizedText.fromJson(json, 'explanation'),
  );

  final String id;
  final LocalizedText text;
  final LocalizedText explanation;
}
