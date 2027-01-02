import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/exam.dart';
import '../l10n/app_localizations.dart';
import '../providers/content_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/option_row.dart';

/// 学習する試験を選ぶ画面。ホームから開くほか、初めて使う人には起動時に出す。
class ExamSelectScreen extends ConsumerWidget {
  /// ホームから開いたとき。選ぶと前の画面に戻る。
  const ExamSelectScreen({super.key}) : isFirstLaunch = false;

  /// 初回の起動。戻る先が無く、選ぶと `needsExamSelectionProvider` が偽になってホームに替わる。
  const ExamSelectScreen.firstLaunch({super.key}) : isFirstLaunch = true;

  final bool isFirstLaunch;

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ExamSelectScreen()));

  void _select(BuildContext context, WidgetRef ref, Exam exam, bool selected) {
    // 閉じ始めたあとのタップで、もう1つ前の画面まで閉じない。
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (!selected) {
      unawaited(ref.read(settingsProvider.notifier).selectExam(exam.id));
    }
    if (!isFirstLaunch) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final selectedId = isFirstLaunch
        ? null
        : ref.watch(selectedExamIdProvider).value;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(left: isFirstLaunch ? 16 : 4, right: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    if (!isFirstLaunch)
                      const BackButton(color: AppColors.textSecondary),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.examSelectTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),
            Expanded(
              child: ref
                  .watch(examListProvider)
                  .when(
                    data: (exams) => ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        for (final exam in exams) ...[
                          OptionRow(
                            label: exam.title.resolve(lang, exam.languages),
                            detail: exam.code,
                            selected: exam.id == selectedId,
                            onTap: () => _select(
                              context,
                              ref,
                              exam,
                              exam.id == selectedId,
                            ),
                          ),
                          const Divider(),
                        ],
                      ],
                    ),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.loadError,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => reloadExams(ref),
                            child: Text(l10n.retry),
                          ),
                        ],
                      ),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
