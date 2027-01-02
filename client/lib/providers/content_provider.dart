import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content_repository.dart';
import '../data/exam.dart';
import '../data/exam_content.dart';
import '../progress/progress_store.dart';
import 'progress_provider.dart';
import 'settings_provider.dart';

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(),
);

/// 設定のうち選んだ試験だけを見る。言語や試験日の変更では動かない。
final _savedExamIdProvider = FutureProvider<String?>(
  (ref) => ref.watch(settingsProvider.selectAsync((s) => s.selectedExamId)),
);

/// 学習中の試験のID。未選択か、選んだ試験が一覧に無ければ先頭の試験。
final selectedExamIdProvider = FutureProvider<String>((ref) async {
  final repository = ref.watch(contentRepositoryProvider);
  final saved = await ref.watch(_savedExamIdProvider.future);
  final examIds = await repository.loadExamIds();
  return saved != null && examIds.contains(saved) ? saved : examIds.first;
});

/// 学習中の試験の章・節と問題。
final examContentProvider = FutureProvider<ExamContent>((ref) async {
  final repository = ref.watch(contentRepositoryProvider);
  return repository.loadExam(await ref.watch(selectedExamIdProvider.future));
});

/// 収録している試験。問題は読まない。試験を選ぶUIだけが使う。
final examListProvider = FutureProvider<List<Exam>>((ref) async {
  final repository = ref.watch(contentRepositoryProvider);
  final examIds = await repository.loadExamIds();
  return Future.wait(examIds.map(repository.loadExamDefinition));
});

/// 起動時に試験選択画面を出すか。まだ選んでおらず、学習データも無く、試験が2つ以上のとき。
/// 判定できなければ出さない。
final needsExamSelectionProvider = FutureProvider<bool>((ref) async {
  final repository = ref.watch(contentRepositoryProvider);
  final store = ProgressStore(ref.watch(sharedPreferencesProvider));
  if (await ref.watch(_savedExamIdProvider.future) != null) return false;
  try {
    if ((await store.savedKeys()).isNotEmpty) return false;
    return (await repository.loadExamIds()).length >= 2;
  } catch (e) {
    debugPrint('試験選択画面を出すか判定できなかった: $e');
    return false;
  }
});

/// 読み込みに失敗した試験データを読み直す。
void reloadExams(WidgetRef ref) {
  ref.invalidate(selectedExamIdProvider);
  ref.invalidate(examContentProvider);
  ref.invalidate(examListProvider);
}
