import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/content_provider.dart';
import '../../screens/exam_select_screen.dart';
import '../../theme/app_colors.dart';

/// 学習中の試験名。タップで試験選択画面を開く。試験が1つなら何も出さない。
class ExamSwitcher extends ConsumerWidget {
  const ExamSwitcher({super.key, required this.examId});

  final String examId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examListProvider).value ?? const [];
    final exam = exams.where((e) => e.id == examId).firstOrNull;
    if (exams.length < 2 || exam == null) return const SizedBox.shrink();

    final lang = Localizations.localeOf(context).languageCode;
    final title = exam.title.resolve(lang, exam.languages);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => ExamSelectScreen.open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  title,
                  semanticsLabel: AppLocalizations.of(context)
                      .examSwitcherLabel(title),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_drop_down,
                size: 24,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
