import 'exam.dart';
import 'exam_content.dart';
import 'localized_text.dart';
import 'question.dart';

// data-design.md 6章のデータ検証。どれも問題点の一覧を返し、空なら合格。

List<String> validateExamIndex(ExamIndex index) => [
  for (final id in _duplicates(index.examIds))
    'exams.json: duplicate exam id "$id"',
];

List<String> validateExamContent(ExamContent content) => [
  ...checkUniqueIds(content),
  ...checkLanguages(content),
  ...checkSectionIds(content),
  ...checkAnswerIds(content),
  ...checkSingleAnswer(content),
  ...checkReferences(content),
  ...checkChapterWeights(content),
];

/// 章・節・問題のIDは試験の中で、選択肢のIDは問題の中で一意。
List<String> checkUniqueIds(ExamContent content) {
  final exam = content.exam;
  final chapters = exam.chapters;
  final sections = [for (final c in chapters) ...c.sections];
  return [
    for (final id in _duplicates(chapters.map((c) => c.id)))
      '${exam.id}: duplicate chapter id "$id"',
    for (final id in _duplicates(sections.map((s) => s.id)))
      '${exam.id}: duplicate section id "$id"',
    for (final id in _duplicates(content.questions.map((q) => q.id)))
      '${exam.id}: duplicate question id "$id"',
    for (final q in content.questions)
      for (final id in _duplicates(q.choices.map((c) => c.id)))
        '${exam.id}: question ${q.id} has duplicate choice id "$id"',
  ];
}

/// `languages` の全言語の本文が、すべての LocalizedText にある。
List<String> checkLanguages(ExamContent content) {
  final exam = content.exam;
  if (exam.languages.isEmpty) return ['${exam.id}: "languages" is empty'];
  return [
    for (final (where, text) in _localizedTexts(content))
      for (final lang in exam.languages)
        if ((text.values[lang] ?? '').trim().isEmpty)
          '${exam.id}: $where has no "$lang" text',
  ];
}

/// 問題の sectionId が exam.json の節にある。
List<String> checkSectionIds(ExamContent content) {
  final sectionIds = {
    for (final c in content.exam.chapters) ...c.sections.map((s) => s.id),
  };
  return [
    for (final q in content.questions)
      if (!sectionIds.contains(q.sectionId))
        '${content.exam.id}: question ${q.id} has unknown section "${q.sectionId}"',
  ];
}

/// 正答が1件以上あり、どの正答IDも選択肢にある。
List<String> checkAnswerIds(ExamContent content) => [
  for (final q in content.questions) ...[
    if (q.answerIds.isEmpty)
      '${content.exam.id}: question ${q.id} has no answer',
    for (final id in q.answerIds)
      if (!q.choices.any((c) => c.id == id))
        '${content.exam.id}: question ${q.id} answer "$id" is not a choice',
  ],
];

/// single の問題は正答が1件。
List<String> checkSingleAnswer(ExamContent content) => [
  for (final q in content.questions)
    if (q.type == QuestionType.single && q.answerIds.length != 1)
      '${content.exam.id}: single question ${q.id} has '
          '${q.answerIds.length} answers',
];

/// 参照URLが1件以上あり、すべて https。
List<String> checkReferences(ExamContent content) => [
  for (final q in content.questions) ...[
    if (q.references.isEmpty)
      '${content.exam.id}: question ${q.id} has no reference',
    for (final url in q.references)
      if (!_isHttpsUrl(url))
        '${content.exam.id}: question ${q.id} reference "$url" is not https',
  ],
];

/// 章の配点（%）の合計が100。
List<String> checkChapterWeights(ExamContent content) {
  final total = content.exam.chapters.fold(0, (sum, c) => sum + c.weight);
  return [
    if (total != 100)
      '${content.exam.id}: chapter weights add up to $total, not 100',
  ];
}

Iterable<(String, LocalizedText)> _localizedTexts(ExamContent content) sync* {
  final exam = content.exam;
  yield ('exam title', exam.title);
  for (final chapter in exam.chapters) {
    yield ('chapter ${chapter.id} title', chapter.title);
    for (final section in chapter.sections) {
      yield ('section ${section.id} title', section.title);
    }
  }
  for (final q in content.questions) {
    yield ('question ${q.id} text', q.question);
    yield ('question ${q.id} explanation', q.explanation);
    for (final choice in q.choices) {
      yield ('question ${q.id} choice ${choice.id} text', choice.text);
      yield (
        'question ${q.id} choice ${choice.id} explanation',
        choice.explanation,
      );
    }
  }
}

List<String> _duplicates(Iterable<String> ids) {
  final seen = <String>{};
  return [
    for (final id in ids)
      if (!seen.add(id)) id,
  ];
}

bool _isHttpsUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}
