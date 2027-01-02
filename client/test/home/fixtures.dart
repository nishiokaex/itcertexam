import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/data/content_repository.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/data/localized_text.dart';
import 'package:itcertexam/home/progress_snapshot.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';

import '../preferences.dart';

/// 実データの試験に、位置で決めた学習データを作る（節IDをテストに書かない）。
/// 1章の先頭4節が習熟度3,3,2,1（バッジ獲得、復習時期は先）、2章の最初の節が
/// 習熟度1で復習時期。保存形式の文字列で返す。ストリークは [seededStreak]。
String seededProgress(Exam exam, Day today) {
  const firstChapterMastery = [3, 3, 2, 1];
  final yesterday = Day.fromDateTime(
    DateTime(today.year, today.month, today.day - 1),
  );
  return ProgressCodec.encode(
    ExamProgress(
      sections: {
        for (final (i, section) in exam.chapters[0].sections.indexed)
          section.id: SectionRecord(
            mastery: firstChapterMastery[i],
            reviewFrom: today,
          ),
        exam.chapters[1].sections.first.id: SectionRecord(
          mastery: 1,
          reviewFrom: yesterday,
        ),
      },
    ),
  );
}

/// [seededProgress] とあわせて使う、今日まで3日のストリーク。
StreakRecord seededStreak(Day today) => StreakRecord(count: 3, lastDay: today);

/// 起動時の試験選択画面を出さない。判定は実データの一覧を読むので、testWidgets では
/// 終わらない。
final noExamSelection = needsExamSelectionProvider.overrideWith(
  (ref) async => false,
);

/// 問題の無い試験データ。復習タブが試験データを読むので、ホームだけを差し替えるテストは
/// これも渡す（実データの読み込みは testWidgets の中で終わらない）。
Override emptyContent([Exam? exam]) => examContentProvider.overrideWith(
  (ref) async => ExamContent(exam: exam ?? examWith([1]), questions: const []),
);

/// 固定の現在時刻。
final fixedNow = DateTime(2026, 12, 8, 12);

/// 章ごとの節数から試験を作る。節IDは「c章-s節」（0始まり）。
Exam examWith(List<int> sectionCounts, {String id = 'test'}) => Exam(
  id: id,
  code: 'TST',
  vendor: 'Test',
  title: const LocalizedText({'ja': '試験', 'en': 'Exam'}),
  languages: const ['ja', 'en'],
  questionFiles: const [],
  chapters: [
    for (final (c, count) in sectionCounts.indexed)
      Chapter(
        id: 'c$c',
        title: LocalizedText({'ja': '章$c', 'en': 'Chapter title $c'}),
        weight: 0,
        sections: [
          for (var s = 0; s < count; s++)
            Section(
              id: 'c$c-s$s',
              title: LocalizedText({'ja': '節$c-$s', 'en': 'Section $c-$s'}),
            ),
        ],
      ),
  ],
);

ProgressSnapshot progressWith(
  Map<String, SectionProgress> sections, {
  int reviewQuestionCount = 0,
}) => ProgressSnapshot(
  sections: sections,
  streak: 0,
  daysToExam: null,
  reviewQuestionCount: reviewQuestionCount,
);

/// assets の実データ。testWidgets の中では読み込みが終わらないので setUpAll で読む。
Future<Exam> loadRealExam() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = ContentRepository();
  final examIds = await repository.loadExamIds();
  return (await repository.loadExam(examIds.first)).exam;
}

/// 幅390、端末の言語と文字の倍率を指定してアプリを開く。
Future<void> pumpHome(
  WidgetTester tester, {
  required List<Override> overrides,
  String lang = 'ja',
  double textScale = 1,
  double height = 1600,
  Map<String, String> saved = const {},
  StreakRecord? streak,
}) async {
  useInMemoryPreferences(saved: saved, streak: streak);
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [Locale(lang)];
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [noExamSelection, ...overrides],
      retry: (_, _) => null,
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}
