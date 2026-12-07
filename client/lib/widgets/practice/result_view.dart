import 'package:material_ui/material_ui.dart';

import '../../data/localized_text.dart';
import '../../l10n/app_localizations.dart';
import '../../practice/practice_session.dart';
import '../../theme/app_colors.dart';
import 'review_row.dart';

/// 正答率、正解数、解答の見直し。
class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.result, required this.resolve});

  final Finished result;
  final String Function(LocalizedText) resolve;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          l10n.practiceAccuracy,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        Text(
          l10n.progressPercent(result.percent),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          l10n.practiceScore(result.correctCount, result.answers.length),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 32),
        Text(
          l10n.practiceReview,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Divider(),
        for (final (i, answer) in result.answers.indexed) ...[
          ReviewRow(number: i + 1, answer: answer, resolve: resolve),
          const Divider(),
        ],
      ],
    );
  }
}
