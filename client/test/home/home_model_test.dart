import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/home/home_model.dart';
import 'package:itcertexam/home/node_state.dart';
import 'package:itcertexam/home/progress_snapshot.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/home_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import '../practice/fixtures.dart';
import '../preferences.dart';
import 'fixtures.dart';

/// 習熟度だけを指定する。
ProgressSnapshot masteries(Map<String, int> mastery) => progressWith({
  for (final e in mastery.entries) e.key: SectionProgress(mastery: e.value),
});

List<NodeState> statesOf(HomeModel model, int chapter) => [
  for (final s in model.chapters[chapter].sections) s.state,
];

void main() {
  test('全未学習: 1章の最初の節がおすすめで、他の章は最初の節だけ学習可能', () {
    final model = buildHomeModel(examWith([3, 2]), masteries({}), 'ja');
    expect(statesOf(model, 0), [
      const Recommended(),
      const Locked(),
      const Locked(),
    ]);
    expect(statesOf(model, 1), [const Learnable(mastery: 0), const Locked()]);
    expect(model.chapters.map((c) => c.progressPercent), [0, 0]);
    expect(model.chapters.map((c) => c.remainingSections), [3, 2]);
    expect(model.chapters.map((c) => c.hasBadge), [false, false]);
  });

  test('章内のロック: 前の節が完了すると次が解放され、未完了の節より後はロック', () {
    final model = buildHomeModel(
      examWith([4, 3]),
      masteries({'c0-s0': 1, 'c1-s0': 2}),
      'ja',
    );
    expect(statesOf(model, 0), [
      const Learnable(mastery: 1),
      const Recommended(),
      const Locked(),
      const Locked(),
    ]);
    expect(statesOf(model, 1), [
      const Learnable(mastery: 2),
      const Learnable(mastery: 0),
      const Locked(),
    ]);
  });

  test('おすすめ: 未完了の節が残る最初の章の、未完了の最初の節だけ', () {
    final model = buildHomeModel(
      examWith([2, 3, 2]),
      masteries({'c0-s0': 1, 'c0-s1': 2, 'c1-s0': 3}),
      'ja',
    );
    expect(statesOf(model, 1), [
      const Mastered(),
      const Recommended(),
      const Locked(),
    ]);
    final recommended = [
      for (final c in model.chapters)
        for (final s in c.sections)
          if (s.state is Recommended) s.label,
    ];
    expect(recommended, ['2-2']);
  });

  test('習熟度3は王冠、復習時期は学習可能と習熟度3の両方に付く', () {
    final model = buildHomeModel(
      examWith([3]),
      progressWith({
        'c0-s0': const SectionProgress(mastery: 3, reviewDue: true),
        'c0-s1': const SectionProgress(mastery: 2, reviewDue: true),
        'c0-s2': const SectionProgress(mastery: 3),
      }),
      'ja',
    );
    expect(statesOf(model, 0), [
      const Mastered(reviewDue: true),
      const Learnable(mastery: 2, reviewDue: true),
      const Mastered(),
    ]);
  });

  test('進捗率は習熟度の合計 ÷（節数×3）を四捨五入', () {
    final model = buildHomeModel(
      examWith([4, 3, 2]),
      masteries({
        ...{'c0-s0': 3, 'c0-s1': 3, 'c0-s2': 2, 'c0-s3': 1}, // 9/12
        ...{'c1-s0': 3, 'c1-s1': 1, 'c1-s2': 1}, // 5/9 = 55.6
        ...{'c2-s0': 1}, // 1/6 = 16.7
      }),
      'ja',
    );
    expect(model.chapters.map((c) => c.progressPercent), [75, 56, 17]);
  });

  test('バッジは章の全節が完了で付き、残り節数は未完了の節の数', () {
    final model = buildHomeModel(
      examWith([2, 4]),
      masteries({'c0-s0': 1, 'c0-s1': 1, 'c1-s0': 3}),
      'ja',
    );
    expect(model.chapters.map((c) => c.hasBadge), [true, false]);
    expect(model.chapters.map((c) => c.remainingSections), [0, 3]);
  });

  test('続きからは、おすすめの節と復習の問題数', () {
    final model = buildHomeModel(
      examWith([2, 2]),
      progressWith({
        'c0-s0': const SectionProgress(mastery: 1),
      }, reviewQuestionCount: 7),
      'ja',
    );
    final entry = model.continueEntry!;
    expect(entry.section.label, '1-2');
    expect(entry.section.title, '節0-1');
    expect(entry.reviewQuestionCount, 7);
  });

  test('全完了: おすすめも続きからも無く、全章にバッジ', () {
    final model = buildHomeModel(
      examWith([1, 2]),
      masteries({'c0-s0': 1, 'c1-s0': 2, 'c1-s1': 3}),
      'ja',
    );
    expect(model.continueEntry, isNull);
    expect(statesOf(model, 1), [const Learnable(mastery: 2), const Mastered()]);
    expect(model.chapters.map((c) => c.hasBadge), [true, true]);
  });

  test('章番号は1始まり、節番号は「章-節」', () {
    final model = buildHomeModel(examWith([2, 3]), masteries({}), 'ja');
    expect(model.chapters.map((c) => c.number), [1, 2]);
    expect(
      [
        for (final c in model.chapters)
          for (final s in c.sections) s.label,
      ],
      ['1-1', '1-2', '2-1', '2-2', '2-3'],
    );
  });

  test('節の項目は節IDを持ち、続きからはおすすめの節を指す', () {
    final model = buildHomeModel(examWith([2, 3]), masteries({}), 'ja');
    expect(
      [
        for (final c in model.chapters)
          for (final s in c.sections) s.id,
      ],
      ['c0-s0', 'c0-s1', 'c1-s0', 'c1-s1', 'c1-s2'],
    );
    expect(model.continueEntry!.section.id, 'c0-s0');
  });

  test('表示言語で解決し、本文が無ければ languages の先頭に戻る', () {
    final exam = examWith([1]);
    final en = buildHomeModel(exam, masteries({}), 'en');
    expect(en.chapters[0].title, 'Chapter title 0');
    expect(en.chapters[0].sections[0].title, 'Section 0-0');

    final fr = buildHomeModel(exam, masteries({}), 'fr');
    expect(fr.chapters[0].title, '章0');
    expect(fr.chapters[0].sections[0].title, '節0-0');
  });

  test('習熟度の範囲外の状態は作れない', () {
    int mastery(int m) => m;
    expect(
      () => Learnable(mastery: mastery(3)),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => SectionProgress(mastery: mastery(4)),
      throwsA(isA<AssertionError>()),
    );
  });

  group('CLF-C02 と保存した学習データ', () {
    late ExamContent content;
    setUpAll(() async => content = await loadRealContent());

    ProviderContainer launch() {
      useInMemoryPreferences(
        saved: {
          content.exam.id: seededProgress(content.exam, const Day(2026, 12, 8)),
        },
        streak: seededStreak(const Day(2026, 12, 8)),
      );
      return ProviderContainer.test(
        overrides: [
          examContentProvider.overrideWith((ref) async => content),
          clockProvider.overrideWithValue(() => fixedNow),
        ],
      );
    }

    test('2章が取り組み中で、2-2がおすすめ', () async {
      final container = launch();
      final model = await container.read(homeModelProvider('ja').future);

      expect(statesOf(model, 0), [
        const Mastered(),
        const Mastered(),
        const Learnable(mastery: 2),
        const Learnable(mastery: 1),
      ]);
      expect(statesOf(model, 1), [
        const Learnable(mastery: 1, reviewDue: true),
        const Recommended(),
        const Locked(),
        const Locked(),
      ]);
      for (final chapter in [2, 3]) {
        final states = statesOf(model, chapter);
        expect(states.first, const Learnable(mastery: 0));
        expect(states.skip(1), everyElement(const Locked()));
      }

      expect(model.chapters.map((c) => c.progressPercent), [75, 8, 0, 0]);
      expect(model.chapters.map((c) => c.hasBadge), [
        true,
        false,
        false,
        false,
      ]);
      expect(model.chapters[1].remainingSections, 3);
      expect(model.chapters[1].title, 'セキュリティとコンプライアンス');
      expect(model.continueEntry!.section.label, '2-2');
      expect(model.continueEntry!.section.title, '責任共有モデル');
      final reviewDue = content.questions.where(
        (q) => q.sectionId == content.exam.chapters[1].sections.first.id,
      );
      expect(model.continueEntry!.reviewQuestionCount, reviewDue.length);
      expect(model.continueEntry!.reviewQuestionCount, greaterThan(0));
      expect((model.streak, model.daysToExam), (3, null));
    });

    test('学習データが無ければ未学習で始まる', () async {
      useInMemoryPreferences();
      final container = ProviderContainer.test(
        overrides: [examContentProvider.overrideWith((ref) async => content)],
      );
      final model = await container.read(homeModelProvider('ja').future);
      expect(statesOf(model, 0).first, const Recommended());
      expect(model.chapters.map((c) => c.progressPercent), [0, 0, 0, 0]);
      expect((model.streak, model.continueEntry!.reviewQuestionCount), (0, 0));
    });

    test('英語では英語の章名と節名', () async {
      final container = launch();
      final model = await container.read(homeModelProvider('en').future);
      expect(model.chapters[1].title, 'Security and Compliance');
      expect(model.continueEntry!.section.title, 'Shared Responsibility Model');
    });
  });

  test('節が0件の章は進捗0%でバッジなし、例外を投げない', () {
    final model = buildHomeModel(examWith([0, 2]), progressWith({}), 'ja');
    expect(model.chapters[0].progressPercent, 0);
    expect(model.chapters[0].hasBadge, isFalse);
  });
}
