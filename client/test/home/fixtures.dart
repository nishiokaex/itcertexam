import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/data/content_repository.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/data/localized_text.dart';
import 'package:itcertexam/home/progress_snapshot.dart';

/// 章ごとの節数から試験を作る。節IDは「c章-s節」（0始まり）。
Exam examWith(List<int> sectionCounts) => Exam(
  id: 'test',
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
  gems: 0,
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
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [Locale(lang)];
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      retry: (_, _) => null,
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}
