import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exam.dart';
import '../home/dummy_progress.dart';
import '../home/home_model.dart';
import '../home/progress_snapshot.dart';
import 'content_provider.dart';

/// 学習中の試験の章・節。
final currentExamProvider = FutureProvider<Exam>(
  (ref) async => (await ref.watch(examContentProvider.future)).exam,
);

/// 学習データの境界。#5 で実データに差し替える。
final progressSnapshotProvider = FutureProvider<ProgressSnapshot>(
  (ref) async => dummyProgress(await ref.watch(currentExamProvider.future)),
);

/// 引数は表示言語の言語コード。
final homeModelProvider = FutureProvider.family<HomeModel, String>((
  ref,
  lang,
) async {
  final exam = ref.watch(currentExamProvider.future);
  final progress = ref.watch(progressSnapshotProvider.future);
  return buildHomeModel(await exam, await progress, lang);
});
