import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../practice/practice_session.dart';
import 'content_provider.dart';
import 'progress_provider.dart';

/// 1回の演習。種は画面を開くときに決めるので、再描画や言語切り替えで問題が変わらない。
typedef PracticeRequest = ({String sectionId, int seed});

/// 演習の種を作る乱数。テストでは種つきの Random に差し替える。
final practiceSeedProvider = Provider<Random>((ref) => Random());

/// 値が null なら、節の問題が0問。
class PracticeNotifier extends AsyncNotifier<PracticeState?> {
  PracticeNotifier(this.request);

  final PracticeRequest request;

  @override
  Future<PracticeState?> build() async {
    final content = await ref.watch(examContentProvider.future);
    return startPractice(
      content.questions,
      sectionId: request.sectionId,
      seed: request.seed,
    );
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
        unawaited(
          ref
              .read(progressProvider.notifier)
              .recordPractice(sectionId: request.sectionId, answers: answers),
        );
      }
    }
  }
}

final practiceProvider = AsyncNotifierProvider.autoDispose
    .family<PracticeNotifier, PracticeState?, PracticeRequest>(
      PracticeNotifier.new,
    );
