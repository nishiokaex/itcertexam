import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import '../practice/fixtures.dart';

const day = Day(2026, 12, 8);

/// [questions] を順に解いた結果。[wrong] の位置（0始まり）だけ間違える。
List<Answer> answersFor(
  List<Question> questions, {
  Set<int> wrong = const {},
}) => [
  for (final (i, q) in questions.indexed)
    Answer(
      item: PracticeItem(
        question: q,
        choiceOrder: [for (final c in q.choices) c.id],
      ),
      selectedChoiceId: wrong.contains(i)
          ? q.choices.firstWhere((c) => !q.answerIds.contains(c.id)).id
          : q.answerIds.first,
    ),
];

/// 節 [sectionId] の [total] 問のうち [correct] 問に正解した結果。
List<Answer> scoreOf(
  int correct,
  int total, {
  String sectionId = 's',
  Set<int> wrong = const {},
}) {
  final questions = questionsFor(sectionId, total);
  final wrongIndexes = wrong.isNotEmpty
      ? wrong
      : {for (var i = correct; i < total; i++) i};
  return answersFor(questions, wrong: wrongIndexes);
}

/// アプリの起動を模した ProviderContainer。同じ保存先を使うので、
/// 作り直すと再起動になる。
ProviderContainer appContainer(
  ExamContent content, {
  DateTime Function()? clock,
}) {
  final container = ProviderContainer(
    overrides: <Override>[
      examContentProvider.overrideWith((ref) async => content),
      if (clock != null) clockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

String encoded(ExamProgress progress) => ProgressCodec.encode(progress);
