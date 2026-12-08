import 'dart:math';

import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/content_repository.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/localized_text.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/providers/practice_provider.dart';
import 'package:itcertexam/widgets/home/continue_card.dart';

import '../home/fixtures.dart';

const choiceIds = ['a', 'b', 'c', 'd'];

/// 節 [sectionId] の4択問題を [count] 問。問題IDは「sectionId#番号」（1始まり）、
/// 正解は番号に応じて a〜d を順に回す。
List<Question> questionsFor(
  String sectionId,
  int count, {
  QuestionType type = QuestionType.single,
}) => [
  for (var n = 1; n <= count; n++)
    Question(
      id: '$sectionId#$n',
      sectionId: sectionId,
      type: type,
      question: LocalizedText({'ja': '問題$n', 'en': 'Question $n'}),
      choices: [
        for (final id in choiceIds)
          Choice(
            id: id,
            text: LocalizedText({'ja': '選択肢$n$id', 'en': 'Choice $n$id'}),
            explanation: LocalizedText({
              'ja': '選択肢の解説$n$id',
              'en': 'Why $n$id',
            }),
          ),
      ],
      answerIds: [choiceIds[(n - 1) % choiceIds.length]],
      explanation: LocalizedText({'ja': '解説$n', 'en': 'Explanation $n'}),
      references: const [],
    ),
];

/// 実データの試験と問題。testWidgets の中では読み込みが終わらないので setUpAll で読む。
Future<ExamContent> loadRealContent() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = ContentRepository();
  return repository.loadExam((await repository.loadExamIds()).first);
}

/// 実データの先頭 [count] 問を、節 [sectionId] の問題に付け替える。
/// 実データは節ごとに1問なので、実際の長さの文で複数問の流れを見るのに使う。
List<Question> realQuestionsIn(
  ExamContent content,
  String sectionId, {
  int count = 5,
}) => [
  for (final q in content.questions.take(count))
    Question(
      id: q.id,
      sectionId: sectionId,
      type: q.type,
      question: q.question,
      choices: q.choices,
      answerIds: q.answerIds,
      explanation: q.explanation,
      references: q.references,
    ),
];

/// 試験 [exam] と問題 [questions] で、全節を未学習（最初の節がおすすめ）にする。
List<Override> practiceOverrides(
  Exam exam,
  List<Question> questions, {
  int seed = 0,
}) => [
  examContentProvider.overrideWith(
    (ref) async => ExamContent(exam: exam, questions: questions),
  ),
  progressSnapshotProvider.overrideWith((ref) async => progressWith({})),
  practiceSeedProvider.overrideWithValue(Random(seed)),
];

/// 幅390でアプリを開き、ホームの「続きから」（最初の節）で演習を始める。
Future<void> pumpPractice(
  WidgetTester tester, {
  required Exam exam,
  required List<Question> questions,
  String lang = 'ja',
  double textScale = 1,
  double height = 844,
  int seed = 0,
}) async {
  await pumpHome(
    tester,
    overrides: practiceOverrides(exam, questions, seed: seed),
    lang: lang,
    textScale: textScale,
    height: height,
  );
  await tester.tap(find.byType(ContinueCard));
  await tester.pumpAndSettle();
}

/// 画面に出ている問題（問題文が見つかるもの）。
Question shownQuestion(List<Question> questions, String lang) =>
    questions.singleWhere(
      (q) =>
          find.text(q.question.resolve(lang, const [])).evaluate().isNotEmpty,
    );

/// 出ている問題の、正解か不正解の選択肢の本文。
String choiceText(
  List<Question> questions,
  String lang, {
  required bool correct,
}) {
  final q = shownQuestion(questions, lang);
  return q.choices
      .firstWhere((c) => q.answerIds.contains(c.id) == correct)
      .text
      .resolve(lang, const []);
}
