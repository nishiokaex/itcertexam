import 'package:material_ui/material_ui.dart';

import '../../data/localized_text.dart';
import '../../practice/practice_session.dart';
import '../../theme/app_colors.dart';
import 'choice_row.dart';

/// 解説での色分け。正解の行は緑、選んだ不正解の行は赤、他はそのまま。
ChoiceMark markFor(Answer answer, String choiceId) {
  if (answer.item.isAnswer(choiceId)) return ChoiceMark.correct;
  if (choiceId == answer.selectedChoiceId) return ChoiceMark.incorrect;
  return ChoiceMark.none;
}

/// 問題文と選択肢。[answer] があれば解説中で、選択肢を色分けして押せなくする。
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.item,
    required this.resolve,
    this.answer,
    this.onSelect,
  });

  final PracticeItem item;
  final String Function(LocalizedText) resolve;
  final Answer? answer;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final answer = this.answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          resolve(item.question.question),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        for (final (i, choice) in item.choices.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          ChoiceRow(
            letter: choiceLetter(i),
            text: resolve(choice.text),
            mark: answer == null ? ChoiceMark.none : markFor(answer, choice.id),
            selected: answer?.selectedChoiceId == choice.id,
            onTap: answer == null ? () => onSelect?.call(choice.id) : null,
          ),
        ],
      ],
    );
  }
}
