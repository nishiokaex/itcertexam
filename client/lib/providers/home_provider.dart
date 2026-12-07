import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exam.dart';
import '../home/dummy_progress.dart';
import '../home/home_model.dart';
import '../home/progress_snapshot.dart';
import 'content_provider.dart';

/// exams.json の先頭の試験。選択UIは別Issue。
final currentExamProvider = FutureProvider<Exam>((ref) async {
  final repository = ref.watch(contentRepositoryProvider);
  final examIds = await repository.loadExamIds();
  return (await repository.loadExam(examIds.first)).exam;
});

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
