import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/question.dart';
import '../practice/practice_session.dart';
import '../progress/answer_history.dart';
import '../progress/day.dart';
import '../progress/progress_rules.dart';
import 'content_provider.dart';
import 'history_provider.dart';
import 'progress_provider.dart';
import 'streak_provider.dart';

/// 1回の演習。種は画面を開くときに決めるので、再描画や言語切り替えで問題が変わらない。
typedef PracticeRequest = ({PracticeTarget target, int seed});

/// 演習の種を作る乱数。テストでは種つきの Random に差し替える。
final practiceSeedProvider = Provider<Random>((ref) => Random());

/// 値が null なら、対象の問題が0問。
class PracticeNotifier extends AsyncNotifier<PracticeState?> {
  PracticeNotifier(this.request);

  final PracticeRequest request;

  /// 解いている試験。結果はこの試験に記録する。
  late String _examId;

  @override
  Future<PracticeState?> build() async {
    final content = await ref.watch(examContentProvider.future);
    _examId = content.exam.id;
    // 演習中に記録が変わっても問題を引き直さないので、watch ではなく read。
    final progress = await ref.read(progressProvider(_examId).future);
    final today = Day.fromDateTime(ref.read(clockProvider)());
    final single = [
      for (final q in content.questions)
        if (q.type == QuestionType.single) q,
    ];
    final questions = switch (request.target) {
      SectionTarget(:final sectionId) => [
        for (final q in single)
          if (q.sectionId == sectionId) q,
      ],
      WrongTarget() => ProgressRules.wrongQuestions(progress, single),
      DueTarget() => ProgressRules.dueSessionQuestions(progress, single, today),
      BookmarkTarget(:final questionId) => [
        for (final q in single)
          if (progress.bookmarkedQuestionIds.contains(q.id) &&
              (questionId == null || q.id == questionId))
            q,
      ],
    };
    return startPractice(questions, seed: request.seed);
  }

  /// 出題中でなければ無視する（連打で2回進まない）。
  void select(String choiceId) {
    if (state.value case final Asking asking) {
      state = AsyncData(asking.select(choiceId));
    }
  }

  /// 解説中でなければ無視する。結果に着いた時点で1回の演習として記録する。
  void next() {
    if (state.value case final Explaining explaining) {
      final next = explaining.next();
      state = AsyncData(next);
      if (next case Finished(:final answers)) {
        final progress = ref.read(progressProvider(_examId).notifier);
        unawaited(switch (request.target) {
          SectionTarget(:final sectionId) => progress.recordPractice(
            sectionId: sectionId,
            answers: answers,
          ),
          DueTarget() => progress.recordDueReview(answers),
          WrongTarget() || BookmarkTarget() => progress.recordReview(answers),
        });
        unawaited(ref.read(streakProvider.notifier).recordToday());
        unawaited(
          ref
              .read(answerHistoryProvider(_examId).notifier)
              .add(
                PracticeRecord.of(
                  target: request.target,
                  answers: answers,
                  finishedAt: ref.read(clockProvider)(),
                ),
              ),
        );
      }
    }
  }
}

final practiceProvider = AsyncNotifierProvider.autoDispose
    .family<PracticeNotifier, PracticeState?, PracticeRequest>(
      PracticeNotifier.new,
    );
