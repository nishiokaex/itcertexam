import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../home/progress_snapshot.dart';
import '../practice/practice_session.dart';
import '../progress/day.dart';
import '../progress/exam_progress.dart';
import '../progress/progress_rules.dart';
import '../progress/progress_store.dart';
import 'content_provider.dart';
import 'history_provider.dart';
import 'settings_provider.dart';
import 'streak_provider.dart';

/// 端末の保存先。テストでは差し替える。
final sharedPreferencesProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

/// 現在時刻。日付をまたぐテストで差し替える。
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// 試験 [examId] の学習データ。
/// 試験ごとに分けるので、保存の途中で試験を切り替えても別の試験に書き込まない。
class ProgressNotifier extends AsyncNotifier<ExamProgress> {
  ProgressNotifier(this.examId);

  final String examId;

  ProgressStore get _store =>
      ProgressStore(ref.read(sharedPreferencesProvider));

  @override
  Future<ExamProgress> build() => _store.load(examId);

  /// 古い版の学習データに入っているストリークは、書き直すと消える。先に引き継ぎを済ませる。
  Future<void> _ready() async {
    await ref.read(streakProvider.future);
    await future;
  }

  /// メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても進める。
  Future<void> _update(ExamProgress Function(ExamProgress) change) async {
    await _ready();
    // await のあとの最新の状態から作る。同じ回に始まった更新が互いを上書きしない。
    final next = change(state.requireValue);
    state = AsyncData(next);
    try {
      await _store.save(examId, next);
    } catch (e) {
      debugPrint('学習データを保存できなかった: $e');
    }
  }

  Day get _today => Day.fromDateTime(ref.read(clockProvider)());

  Future<void> recordPractice({
    required String sectionId,
    required List<Answer> answers,
  }) => _update(
    (current) => ProgressRules.recordPractice(
      current,
      sectionId: sectionId,
      answers: answers,
      today: _today,
    ),
  );

  /// 間違えた問題とブックマークの演習の結果。
  Future<void> recordReview(List<Answer> answers) => _update(
    (current) => ProgressRules.recordReview(current, answers: answers),
  );

  /// 復習時期の節の演習の結果。
  Future<void> recordDueReview(List<Answer> answers) => _update(
    (current) =>
        ProgressRules.recordDueReview(current, answers: answers, today: _today),
  );

  Future<void> toggleBookmark(String questionId) =>
      _update((current) => ProgressRules.toggleBookmark(current, questionId));

  /// この試験の学習履歴（解答の記録を含む）とブックマークを消して未学習に戻す。
  /// ストリーク、ほかの試験、設定（試験日、言語）は消さない。
  /// 記録と同じく、メモリ上の状態を先に更新し、保存の削除に失敗しても進める。
  Future<void> clear() async {
    await _ready();
    state = const AsyncData(ExamProgress.empty);
    try {
      await _store.remove(examId);
    } catch (e) {
      debugPrint('学習データを削除できなかった: $e');
    }
    await ref.read(answerHistoryProvider(examId).notifier).clear();
  }
}

/// 引数は試験ID。
final progressProvider =
    AsyncNotifierProvider.family<ProgressNotifier, ExamProgress, String>(
      ProgressNotifier.new,
    );

/// ホームの入力。学習中の試験のデータから作る。
final progressSnapshotProvider = FutureProvider<ProgressSnapshot>((ref) async {
  final content = await ref.watch(examContentProvider.future);
  final progress = await ref.watch(progressProvider(content.exam.id).future);
  final streak = await ref.watch(streakProvider.future);
  final examDate = await ref.watch(examDateProvider.future);
  final today = Day.fromDateTime(ref.watch(clockProvider)());
  return ProgressRules.snapshot(
    progress,
    content.exam,
    content.questions,
    today,
    streak: streak,
    examDate: examDate,
  );
});
