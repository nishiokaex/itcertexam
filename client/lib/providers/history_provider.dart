import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/answer_history.dart';
import '../progress/history_store.dart';
import 'content_provider.dart';
import 'progress_provider.dart';

/// 学習中の試験の解答の記録。
class AnswerHistoryNotifier extends AsyncNotifier<AnswerHistory> {
  HistoryStore get _store => HistoryStore(ref.read(sharedPreferencesProvider));

  Future<String> get _examId async =>
      (await ref.read(examContentProvider.future)).exam.id;

  @override
  Future<AnswerHistory> build() async {
    final content = await ref.watch(examContentProvider.future);
    return _store.load(content.exam.id);
  }

  /// メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても進める。
  Future<void> add(PracticeRecord record) async {
    await future;
    // await のあとの最新の状態から作る。続けて始まった記録が互いを上書きしない。
    final next = state.requireValue.add(record);
    state = AsyncData(next);
    try {
      await _store.save(await _examId, next);
    } catch (e) {
      debugPrint('解答の記録を保存できなかった: $e');
    }
  }

  /// すべて消す。学習履歴の削除（`ProgressNotifier.clear`）から呼ぶ。
  Future<void> clear() async {
    await future;
    state = const AsyncData(AnswerHistory.empty);
    try {
      await _store.remove(await _examId);
    } catch (e) {
      debugPrint('解答の記録を削除できなかった: $e');
    }
  }
}

final answerHistoryProvider =
    AsyncNotifierProvider<AnswerHistoryNotifier, AnswerHistory>(
      AnswerHistoryNotifier.new,
    );
