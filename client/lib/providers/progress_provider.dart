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

/// 端末の保存先。テストでは差し替える。
final sharedPreferencesProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

/// 現在時刻。日付をまたぐテストで差し替える。
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// 学習中の試験の学習データ。
class ProgressNotifier extends AsyncNotifier<ExamProgress> {
  ProgressStore get _store =>
      ProgressStore(ref.read(sharedPreferencesProvider));

  Future<String> get _examId async =>
      (await ref.read(examContentProvider.future)).exam.id;

  @override
  Future<ExamProgress> build() async {
    final content = await ref.watch(examContentProvider.future);
    return _store.load(content.exam.id);
  }

  /// メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても進める。
  Future<void> _update(ExamProgress Function(ExamProgress) change) async {
    await future;
    // await のあとの最新の状態から作る。同じ回に始まった更新が互いを上書きしない。
    final next = change(state.requireValue);
    state = AsyncData(next);
    try {
      await _store.save(await _examId, next);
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
    (current) =>
        ProgressRules.recordReview(current, answers: answers, today: _today),
  );

  /// 復習時期の節の演習の結果。
  Future<void> recordDueReview(List<Answer> answers) => _update(
    (current) =>
        ProgressRules.recordDueReview(current, answers: answers, today: _today),
  );

  Future<void> toggleBookmark(String questionId) =>
      _update((current) => ProgressRules.toggleBookmark(current, questionId));

  /// 学習履歴（解答の記録を含む）とブックマークを消して未学習に戻す。設定（試験日、言語）は消さない。
  /// 記録と同じく、メモリ上の状態を先に更新し、保存の削除に失敗しても進める。
  Future<void> clear() async {
    await future;
    state = const AsyncData(ExamProgress.empty);
    try {
      await _store.remove(await _examId);
    } catch (e) {
      debugPrint('学習データを削除できなかった: $e');
    }
    await ref.read(answerHistoryProvider.notifier).clear();
  }
}

final progressProvider = AsyncNotifierProvider<ProgressNotifier, ExamProgress>(
  ProgressNotifier.new,
);

/// ホームの入力。学習データと試験データから作る。
final progressSnapshotProvider = FutureProvider<ProgressSnapshot>((ref) async {
  final content = await ref.watch(examContentProvider.future);
  final progress = await ref.watch(progressProvider.future);
  final examDate = await ref.watch(examDateProvider.future);
  final today = Day.fromDateTime(ref.watch(clockProvider)());
  return ProgressRules.snapshot(
    progress,
    content.exam,
    content.questions,
    today,
    examDate: examDate,
  );
});
