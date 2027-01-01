import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_rules.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import 'fixtures.dart';

ExamProgress after(
  ExamProgress progress,
  int correct,
  int total, {
  Day today = day,
  String sectionId = 's',
}) => ProgressRules.recordPractice(
  progress,
  sectionId: sectionId,
  answers: scoreOf(correct, total, sectionId: sectionId),
  today: today,
);

ExamProgress withSection(int mastery, {Day? reviewFrom}) => ExamProgress(
  sections: {'s': SectionRecord(mastery: mastery, reviewFrom: reviewFrom)},
);

void main() {
  group('習熟度', () {
    test('正答率80%で上がり、79%では上がらない（100問）', () {
      expect(after(ExamProgress.empty, 80, 100).sections['s']!.mastery, 1);
      expect(after(ExamProgress.empty, 79, 100).sections['s']?.mastery ?? 0, 0);
    });

    test('4/5と8/10は合格、3/4と7/9（77.8%）は不合格', () {
      int mastery(int correct, int total) =>
          after(ExamProgress.empty, correct, total).sections['s']!.mastery;
      expect(mastery(4, 5), 1);
      expect(mastery(8, 10), 1);
      expect(mastery(3, 4), 0);
      expect(mastery(7, 9), 0);
    });

    test('上限は最大値で、不合格でも下がらない', () {
      var progress = ExamProgress.empty;
      for (var i = 0; i < ProgressRules.maxMastery + 2; i++) {
        progress = after(progress, 10, 10);
      }
      expect(progress.sections['s']!.mastery, ProgressRules.maxMastery);
      progress = after(progress, 0, 10);
      expect(progress.sections['s']!.mastery, ProgressRules.maxMastery);
    });

    test('0問の演習は何も変えない', () {
      final progress = withSection(2, reviewFrom: day);
      expect(
        ProgressRules.recordPractice(
          progress,
          sectionId: 's',
          answers: const [],
          today: const Day(2026, 12, 9),
        ),
        same(progress),
      );
    });
  });

  group('節の解放・章の進捗・バッジ', () {
    test('章の最初の節は常に解放、以降は前の節が完了で解放', () {
      expect(ProgressRules.isUnlocked([0, 0, 0], 0), isTrue);
      expect(ProgressRules.isUnlocked([0, 0, 0], 1), isFalse);
      expect(ProgressRules.isUnlocked([1, 0, 0], 1), isTrue);
      expect(ProgressRules.isUnlocked([1, 0, 0], 2), isFalse);
      expect(ProgressRules.isUnlocked([0, 3, 3], 1), isFalse);
    });

    test('完了は習熟度1以上', () {
      expect(ProgressRules.isCompleted(0), isFalse);
      expect(ProgressRules.isCompleted(1), isTrue);
    });

    test('章の進捗率は習熟度の合計 ÷（節数×最大）の四捨五入', () {
      expect(ProgressRules.chapterPercent([]), 0);
      expect(ProgressRules.chapterPercent([0, 0]), 0);
      expect(ProgressRules.chapterPercent([1, 0, 0, 0, 0]), 7); // 6.67
      expect(ProgressRules.chapterPercent([1, 0, 0]), 11); // 11.1
      expect(ProgressRules.chapterPercent([3, 1, 1]), 56); // 55.6
      expect(ProgressRules.chapterPercent([3, 3, 3]), 100);
      expect(ProgressRules.chapterPercent([1, 0, 0, 0, 0, 0, 0, 0]), 4); // 4.17
    });

    test('バッジは章の全節が完了で付く。節が無い章には付かない', () {
      expect(ProgressRules.hasBadge([1, 3, 2]), isTrue);
      expect(ProgressRules.hasBadge([1, 0, 3]), isFalse);
      expect(ProgressRules.hasBadge([]), isFalse);
    });

    test('おすすめは未完了の節が残る最初の章。全完了なら無い', () {
      expect(
        ProgressRules.recommendedChapter([
          [1, 1],
          [1, 0],
          [0, 0],
        ]),
        1,
      );
      expect(
        ProgressRules.recommendedChapter([
          [0, 0],
          [1, 1],
        ]),
        0,
      );
      expect(
        ProgressRules.recommendedChapter([
          [1, 3],
          [2],
        ]),
        isNull,
      );
    });
  });

  group('復習時期', () {
    test('習熟度ごとに1/3/7日後の前日は出ず、当日と翌日以降は出る', () {
      for (final (mastery, interval) in [(1, 1), (2, 3), (3, 7)]) {
        final record = SectionRecord(mastery: mastery, reviewFrom: day);
        Day plus(int days) =>
            Day.fromDateTime(DateTime(day.year, day.month, day.day + days));
        expect(ProgressRules.isReviewDue(record, plus(interval - 1)), isFalse);
        expect(ProgressRules.isReviewDue(record, plus(interval)), isTrue);
        expect(ProgressRules.isReviewDue(record, plus(interval + 1)), isTrue);
      }
    });

    test('値と配列の長さが最大の習熟度に合っている', () {
      expect(ProgressRules.reviewIntervalDays.length, ProgressRules.maxMastery);
    });

    test('習熟度0、記録なし、基準日なしでは出さない', () {
      const late = Day(2027, 1, 1);
      expect(ProgressRules.isReviewDue(null, late), isFalse);
      expect(
        ProgressRules.isReviewDue(const SectionRecord(mastery: 0), late),
        isFalse,
      );
      expect(
        ProgressRules.isReviewDue(const SectionRecord(mastery: 2), late),
        isFalse,
      );
    });

    test('合格した演習の日が基準日になり、復習時期が消える', () {
      final due = withSection(1, reviewFrom: day);
      const later = Day(2026, 12, 10);
      expect(ProgressRules.isReviewDue(due.sections['s'], later), isTrue);
      final passed = after(due, 10, 10, today: later);
      expect(passed.sections['s']!.reviewFrom, later);
      expect(ProgressRules.isReviewDue(passed.sections['s'], later), isFalse);
    });

    test('上限で合格しても基準日が動く', () {
      final progress = withSection(ProgressRules.maxMastery, reviewFrom: day);
      const later = Day(2026, 12, 20);
      final passed = after(progress, 10, 10, today: later);
      expect(passed.sections['s']!.reviewFrom, later);
    });

    test('基準未満の演習は基準日を動かさず、復習時期のまま', () {
      final due = withSection(2, reviewFrom: day);
      const later = Day(2026, 12, 12);
      final failed = after(due, 5, 10, today: later);
      expect(failed.sections['s']!.reviewFrom, day);
      expect(failed.sections['s']!.mastery, 2);
      expect(ProgressRules.isReviewDue(failed.sections['s'], later), isTrue);
    });

    test('未学習の節で不合格なら基準日は付かない', () {
      final failed = after(ExamProgress.empty, 0, 10);
      expect(failed.sections['s']!.reviewFrom, isNull);
    });
  });

  group('ストリーク', () {
    StreakRecord streakAfterDays(List<Day> days) {
      var streak = const StreakRecord();
      for (final d in days) {
        streak = ProgressRules.streakAfter(streak, d);
      }
      return streak;
    }

    test('時計が2日以上戻っても、数と最後の日は変わらない', () {
      const streak = StreakRecord(count: 5, lastDay: Day(2026, 12, 10));
      final back = ProgressRules.streakAfter(streak, const Day(2026, 12, 8));
      expect(back.count, 5);
      expect(back.lastDay, const Day(2026, 12, 10));
      final again = ProgressRules.streakAfter(back, const Day(2026, 12, 10));
      expect(again.count, 5);
    });

    test('同じ日は増えず、翌日で+1、2日空くと1に戻る', () {
      const d = Day(2026, 12, 8);
      expect(streakAfterDays([d]).count, 1);
      expect(streakAfterDays([d, d]).count, 1);
      expect(streakAfterDays([d, const Day(2026, 12, 9)]).count, 2);
      expect(
        streakAfterDays([d, const Day(2026, 12, 9), const Day(2026, 12, 9)])
            .count,
        2,
      );
      expect(streakAfterDays([d, const Day(2026, 12, 10)]).count, 1);
      expect(
        streakAfterDays([d, const Day(2026, 12, 9), const Day(2026, 12, 12)])
            .count,
        1,
      );
    });

    test('月またぎ・年またぎ・うるう日で続く', () {
      expect(
        streakAfterDays([const Day(2026, 1, 31), const Day(2026, 2, 1)]).count,
        2,
      );
      expect(
        streakAfterDays([const Day(2026, 12, 31), const Day(2027, 1, 1)]).count,
        2,
      );
      expect(
        streakAfterDays([const Day(2028, 2, 28), const Day(2028, 2, 29)]).count,
        2,
      );
      expect(
        streakAfterDays([const Day(2028, 2, 28), const Day(2028, 3, 1)]).count,
        1,
      );
    });

    test('夏時間の日（23時間・25時間の日）をまたいでも1日ずつ数える', () {
      expect(
        streakAfterDays([
          const Day(2026, 3, 7),
          const Day(2026, 3, 8),
          const Day(2026, 3, 9),
        ]).count,
        3,
      );
      expect(
        streakAfterDays([
          const Day(2026, 10, 31),
          const Day(2026, 11, 1),
          const Day(2026, 11, 2),
        ]).count,
        3,
      );
      expect(const Day(2026, 3, 8).daysUntil(const Day(2026, 3, 9)), 1);
    });

    test('昨日まで続いていれば今日まだでも数字を残し、2日空くと0', () {
      const streak = StreakRecord(count: 4, lastDay: Day(2026, 12, 8));
      expect(ProgressRules.activeStreak(streak, const Day(2026, 12, 8)), 4);
      expect(ProgressRules.activeStreak(streak, const Day(2026, 12, 9)), 4);
      expect(ProgressRules.activeStreak(streak, const Day(2026, 12, 10)), 0);
      expect(ProgressRules.activeStreak(const StreakRecord(), day), 0);
    });

    test('不合格の演習でもストリークは続く', () {
      expect(after(ExamProgress.empty, 0, 10).streak.count, 1);
    });
  });

  group('間違えた問題と復習の問題数', () {
    ExamProgress practice(ExamProgress p, Set<int> wrong) =>
        ProgressRules.recordPractice(
          p,
          sectionId: 's',
          answers: answersFor(questionsFor('s', 4), wrong: wrong),
          today: day,
        );

    test('間違えた問題は回数0で加わり、1回の正解では残る', () {
      var progress = practice(ExamProgress.empty, {0, 2});
      expect(progress.wrongStreaks, {'s#1': 0, 's#3': 0});

      progress = practice(progress, {2, 3});
      expect(progress.wrongStreaks, {'s#1': 1, 's#3': 0, 's#4': 0});
    });

    test('連続2回正解で外れ、正解のあとに間違えると0に戻る', () {
      var progress = practice(ExamProgress.empty, {0});
      progress = practice(progress, {}); // 正解1回
      expect(progress.wrongStreaks, {'s#1': 1});
      progress = practice(progress, {0}); // 不正解で0
      expect(progress.wrongStreaks, {'s#1': 0});
      progress = practice(progress, {});
      expect(progress.wrongStreaks, {'s#1': 1});
      progress = practice(progress, {});
      expect(progress.wrongStreaks, isEmpty);
    });

    test('一覧に無い問題の正解は数えない', () {
      expect(practice(ExamProgress.empty, {}).wrongStreaks, isEmpty);
    });

    test('recordReview は連続正解とストリークを更新し、習熟度と基準日を変えない', () {
      const base = ExamProgress(
        sections: {
          's': SectionRecord(mastery: 2, reviewFrom: Day(2026, 12, 1)),
        },
        wrongStreaks: {'s#1': 1, 's#2': 0},
        bookmarkedQuestionIds: {'s#3'},
        streak: StreakRecord(count: 4, lastDay: Day(2026, 12, 7)),
      );
      final next = ProgressRules.recordReview(
        base,
        answers: answersFor(questionsFor('s', 2), wrong: {1}),
        today: day,
      );
      expect(next.wrongStreaks, {'s#2': 0});
      expect(next.sections['s']!.mastery, 2);
      expect(next.sections['s']!.reviewFrom, const Day(2026, 12, 1));
      expect(next.streak.count, 5);
      expect(next.streak.lastDay, day);
      expect(next.bookmarkedQuestionIds, {'s#3'});
    });

    test('0問の復習は何も変えない', () {
      final base = withSection(1, reviewFrom: const Day(2026, 12, 1));
      for (final next in [
        ProgressRules.recordReview(base, answers: const [], today: day),
        ProgressRules.recordDueReview(base, answers: const [], today: day),
      ]) {
        expect(encoded(next), encoded(base));
      }
    });

    group('復習時期の節の演習', () {
      const old = Day(2026, 12, 1);
      const due = SectionRecord(mastery: 1, reviewFrom: old);

      ExamProgress review(ExamProgress progress, List<Answer> answers) =>
          ProgressRules.recordDueReview(progress, answers: answers, today: day);

      test('節ごとに判定し、合格した節だけ基準日が動く。習熟度は変わらない', () {
        final next = review(
          const ExamProgress(sections: {'a': due, 'b': due, 'c': due}),
          [
            ...scoreOf(4, 5, sectionId: 'a'), // 80%ちょうど
            ...scoreOf(3, 4, sectionId: 'b'), // 75%。全体では基準以上
          ],
        );
        expect(next.sections['a']!.reviewFrom, day);
        expect(next.sections['b']!.reviewFrom, old);
        expect(next.sections['c']!.reviewFrom, old, reason: '出ていない節');
        expect([for (final r in next.sections.values) r.mastery], [1, 1, 1]);
        expect(ProgressRules.isReviewDue(next.sections['a'], day), isFalse);
        expect(ProgressRules.isReviewDue(next.sections['b'], day), isTrue);
      });

      test('連続正解とストリークも更新し、ブックマークは変えない', () {
        final next = review(
          const ExamProgress(
            sections: {'a': due},
            wrongStreaks: {'a#1': 1},
            bookmarkedQuestionIds: {'a#2'},
            streak: StreakRecord(count: 1, lastDay: Day(2026, 12, 7)),
          ),
          scoreOf(1, 2, sectionId: 'a'),
        );
        expect(next.wrongStreaks, {'a#2': 0});
        expect(next.streak.count, 2);
        expect(next.bookmarkedQuestionIds, {'a#2'});
      });

      test('復習時期でない節と未学習の節の記録は変えない', () {
        const notDue = SectionRecord(mastery: 3, reviewFrom: Day(2026, 12, 7));
        final next = review(const ExamProgress(sections: {'a': notDue}), [
          ...scoreOf(2, 2, sectionId: 'a'),
          ...scoreOf(2, 2, sectionId: 'new'),
        ]);
        expect(next.sections.keys, ['a']);
        expect(next.sections['a']!.reviewFrom, const Day(2026, 12, 7));
      });
    });

    group('復習時期の節の演習に出す問題', () {
      Map<String, int> pick(
        Map<String, SectionRecord> sections,
        Map<String, int> counts,
      ) {
        final picked = ProgressRules.dueSessionQuestions(
          ExamProgress(sections: sections),
          [for (final e in counts.entries) ...questionsFor(e.key, e.value)],
          day,
        );
        final result = <String, int>{};
        for (final q in picked) {
          result[q.sectionId] = (result[q.sectionId] ?? 0) + 1;
        }
        return result;
      }

      SectionRecord since(int dayOfMonth, {int mastery = 1}) => SectionRecord(
        mastery: mastery,
        reviewFrom: Day(2026, 12, dayOfMonth),
      );

      test('時期を過ぎた日数の多い節から、全問が10問に収まる節だけを入れる', () {
        // 過ぎた日数は a=1、b=4、c=3、d=2。b(5)、c(6問は入らない)、d(4)、a(1)。
        expect(
          pick(
            {'a': since(6), 'b': since(3), 'c': since(4), 'd': since(5)},
            {'a': 1, 'b': 5, 'c': 6, 'd': 4},
          ),
          {'b': 5, 'd': 4, 'a': 1},
        );
      });

      test('日数は、習熟度ごとの間隔を過ぎてから数える', () {
        // a は7日後の12/8に時期（0日超過）、b は1日後の12/7に時期（1日超過）。
        expect(
          pick({'a': since(1, mastery: 3), 'b': since(6)}, {'a': 6, 'b': 6}),
          {'b': 6},
        );
      });

      test('同じ日数なら試験の順', () {
        expect(pick({'b': since(3), 'a': since(3)}, {'a': 6, 'b': 6}), {
          'a': 6,
        });
      });

      test('10問を超える節は、その節だけを出す', () {
        expect(pick({'a': since(3), 'b': since(4)}, {'a': 12, 'b': 1}), {
          'a': 12,
        });
      });

      test('復習時期の節が無ければ空', () {
        expect(pick({'a': since(8)}, {'a': 3}), isEmpty);
      });
    });

    test('復習時期の節の問題は、基準日から間隔が過ぎた当日から出る', () {
      // 習熟度1は1日後。
      final progress = withSection(1, reviewFrom: const Day(2026, 12, 7));
      final questions = questionsFor('s', 2);
      expect(
        ProgressRules.dueQuestions(progress, questions, const Day(2026, 12, 7)),
        isEmpty,
      );
      expect(
        ProgressRules.dueQuestions(progress, questions, day),
        hasLength(2),
      );
    });

    test('2区分の和集合の件数は重なりを1回と数える', () {
      final questions = questionsFor('s', 3);
      final progress = ExamProgress(
        sections: {
          's': const SectionRecord(mastery: 1, reviewFrom: Day(2026, 12, 1)),
        },
        wrongStreaks: const {'s#1': 0},
      );
      expect(ProgressRules.wrongQuestions(progress, questions), hasLength(1));
      expect(
        ProgressRules.dueQuestions(progress, questions, day),
        hasLength(3),
      );
      expect(ProgressRules.reviewQuestionIds(progress, questions, day), {
        's#1',
        's#2',
        's#3',
      });
      expect(ProgressRules.reviewQuestionCount(progress, questions, day), 3);
    });

    test('ブックマークを付け外しする', () {
      var progress = ProgressRules.toggleBookmark(ExamProgress.empty, 'q1');
      expect(progress.bookmarkedQuestionIds, {'q1'});
      progress = ProgressRules.toggleBookmark(progress, 'q2');
      expect(progress.bookmarkedQuestionIds, {'q1', 'q2'});
      progress = ProgressRules.toggleBookmark(progress, 'q1');
      expect(progress.bookmarkedQuestionIds, {'q2'});
    });

    test('節の演習は、ブックマークと他の節の記録を変えない', () {
      final base = const ExamProgress(bookmarkedQuestionIds: {'x'});
      expect(practice(base, {0}).bookmarkedQuestionIds, {'x'});
    });

    test('復習の問題数は、間違えたままと復習時期の節の和集合（重なりは1回）', () {
      final questions = [
        ...questionsFor('a', 3), // 復習時期
        ...questionsFor('b', 2), // 復習時期ではない
        ...questionsFor('c', 2, type: QuestionType.multiple), // 演習に出ない
      ];
      final progress = ExamProgress(
        sections: {
          'a': const SectionRecord(mastery: 1, reviewFrom: Day(2026, 12, 1)),
          'b': const SectionRecord(mastery: 1, reviewFrom: Day(2026, 12, 8)),
          'c': const SectionRecord(mastery: 1, reviewFrom: Day(2026, 12, 1)),
        },
        wrongStreaks: const {'a#1': 0, 'b#2': 1, 'gone#1': 0, 'c#1': 0},
      );
      // a#1〜a#3 と b#2。消えた問題と複数選択は数えない。
      expect(ProgressRules.reviewQuestionCount(progress, questions, day), 4);
    });
  });

  group('ホーム用の入力', () {
    final exam = examWith([2, 1]);

    test('節ごとの習熟度と復習時期、ストリークを作り、試験に無い節は無視する', () {
      final progress = ExamProgress(
        sections: {
          'c0-s0': const SectionRecord(
            mastery: 2,
            reviewFrom: Day(2026, 12, 1),
          ),
          'gone': const SectionRecord(mastery: 3),
        },
        streak: const StreakRecord(count: 5, lastDay: Day(2026, 12, 7)),
      );
      final snapshot = ProgressRules.snapshot(
        progress,
        exam,
        questionsFor('c0-s0', 3),
        day,
      );
      expect(snapshot.sections.keys, ['c0-s0']);
      expect(snapshot.sections['c0-s0']!.mastery, 2);
      expect(snapshot.sections['c0-s0']!.reviewDue, isTrue);
      expect(snapshot.streak, 5);
      expect(snapshot.reviewQuestionCount, 3);
      expect(snapshot.daysToExam, isNull);
    });
  });

  group('試験までの日数', () {
    int? days(Day? examDate, Day today) =>
        ProgressRules.daysToExam(examDate, today);

    test('試験日が今日なら0、明日なら1、過ぎていれば無し', () {
      expect(days(const Day(2026, 12, 8), day), 0);
      expect(days(const Day(2026, 12, 9), day), 1);
      expect(days(const Day(2026, 12, 7), day), isNull);
      expect(days(const Day(2020, 1, 1), day), isNull);
    });

    test('試験日が未設定なら無し', () => expect(days(null, day), isNull));

    test('月またぎ、年またぎ、うるう日をまたいで暦の日数を数える', () {
      expect(days(const Day(2026, 3, 1), const Day(2026, 2, 27)), 2);
      expect(days(const Day(2028, 3, 1), const Day(2028, 2, 27)), 3);
      expect(days(const Day(2027, 1, 2), const Day(2026, 12, 31)), 2);
      expect(days(const Day(2027, 12, 8), day), 365);
    });

    test('夏時間の日をまたいでもずれない', () {
      expect(days(const Day(2026, 3, 9), const Day(2026, 3, 8)), 1);
      expect(days(const Day(2026, 11, 2), const Day(2026, 11, 1)), 1);
    });

    test('ホーム用の入力に試験日までの日数が入る', () {
      int? snapshotDays(Day? examDate) => ProgressRules.snapshot(
        ExamProgress.empty,
        examWith([1]),
        const [],
        day,
        examDate: examDate,
      ).daysToExam;
      expect(snapshotDays(const Day(2026, 12, 26)), 18);
      expect(snapshotDays(day), 0);
      expect(snapshotDays(const Day(2026, 12, 1)), isNull);
      expect(snapshotDays(null), isNull);
    });
  });
}
