import 'package:material_ui/material_ui.dart';

import '../../data/localized_text.dart';
import '../../l10n/app_localizations.dart';
import '../../practice/practice_session.dart';
import '../../theme/app_colors.dart';
import 'choice_row.dart';
import 'question_view.dart';

/// 正誤の帯、問題の解説、各選択肢の解説。
class ExplanationView extends StatelessWidget {
  const ExplanationView({
    super.key,
    required this.answer,
    required this.resolve,
  });

  final Answer answer;
  final String Function(LocalizedText) resolve;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final correct = answer.isCorrect;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 解答の直後に、正誤を読み上げる。
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: correct ? AppColors.doneTint : AppColors.incorrectTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                ExcludeSemantics(child: MarkIcon(correct: correct)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    correct ? l10n.practiceCorrect : l10n.practiceIncorrect,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _Heading(l10n.practiceExplanation),
        const SizedBox(height: 4),
        _Body(resolve(answer.item.question.explanation)),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 16),
        _Heading(l10n.practiceChoiceExplanations),
        for (final (i, choice) in answer.item.choices.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LetterBadge(
                    letter: choiceLetter(i),
                    mark: markFor(answer, choice.id),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _Body(resolve(choice.explanation))),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 14,
      color: AppColors.textPrimary,
      height: 1.5,
    ),
  );
}
