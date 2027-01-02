import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';
import '../profile/fixtures.dart' show examId, launchApp, openTab;

/// 2章（各2節）の試験。c0-s0 に4問（問題1〜4）、c0-s1 に2問（問題5、6）。
/// 画面の問題文で問題を見分けるので、本文が重ならないよう番号を続ける。
final reviewContent = ExamContent(
  exam: examWith([2, 2]),
  questions: [...questionsFor('c0-s0', 4), ...questionsFor('c0-s1', 6).skip(4)],
);

/// c0-s0 は習熟度1で復習時期（4問）。間違えたままは c0-s0#2 と c0-s1#5。
/// 重なるのは c0-s0#2 なので、区分の件数は 2問 と 4問、合計は 5問。
/// ブックマークは c0-s1#6 と c0-s0#1。
String reviewProgress(Day today) {
  final yesterday = Day.fromDateTime(
    DateTime(today.year, today.month, today.day - 1),
  );
  return ProgressCodec.encode(
    ExamProgress(
      sections: {'c0-s0': SectionRecord(mastery: 1, reviewFrom: yesterday)},
      wrongStreaks: const {'c0-s0#2': 1, 'c0-s1#5': 0},
      bookmarkedQuestionIds: const {'c0-s1#6', 'c0-s0#1'},
    ),
  );
}

/// 保存先は触らずにアプリを起動し、復習タブを開く。続けて呼ぶと再起動になる。
Future<void> relaunchReview(
  WidgetTester tester, {
  String lang = 'ja',
  double textScale = 1,
  double height = 1000,
  bool openReviewTab = true,
}) async {
  await launchApp(
    tester,
    overrides: [
      examContentProvider.overrideWith((ref) async => reviewContent),
      clockProvider.overrideWithValue(() => fixedNow),
    ],
    deviceLanguage: lang,
    textScale: textScale,
    height: height,
  );
  if (openReviewTab) await openTab(tester, lang == 'ja' ? '復習' : 'Review');
}

/// 保存データを入れて起動し、復習タブを開く。[empty] なら未学習。
Future<void> pumpReview(
  WidgetTester tester, {
  String lang = 'ja',
  bool empty = false,
  double textScale = 1,
  double height = 1000,
  bool openReviewTab = true,
}) async {
  useInMemoryPreferences(
    saved: empty ? {} : {examId: reviewProgress(Day.fromDateTime(fixedNow))},
    streak: empty
        ? null
        : StreakRecord(count: 1, lastDay: Day.fromDateTime(fixedNow)),
  );
  await relaunchReview(
    tester,
    lang: lang,
    textScale: textScale,
    height: height,
    openReviewTab: openReviewTab,
  );
}

/// 出ている問題の正解の選択肢を選ぶ。
Future<void> answerShown(WidgetTester tester, {String lang = 'ja'}) async {
  final choice = find.text(
    choiceText(reviewContent.questions, lang, correct: true),
  );
  await tester.ensureVisible(choice);
  await tester.pumpAndSettle();
  await tester.tap(choice);
  await tester.pumpAndSettle();
}
