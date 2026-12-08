import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exam.dart';
import '../home/home_model.dart';
import 'content_provider.dart';
import 'progress_provider.dart';

/// 学習中の試験の章・節。
final currentExamProvider = FutureProvider<Exam>(
  (ref) async => (await ref.watch(examContentProvider.future)).exam,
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
