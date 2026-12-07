import 'package:material_ui/material_ui.dart';

import '../../data/localized_text.dart';
import '../../l10n/app_localizations.dart';
import '../../practice/practice_session.dart';
import '../../theme/app_colors.dart';
import 'choice_row.dart';

/// 見直しの1問。タップで、あなたの答え、正解、解説を開閉する。
class ReviewRow extends StatefulWidget {
  const ReviewRow({
    super.key,
    required this.number,
    required this.answer,
    required this.resolve,
  });

  /// 1始まり。
  final int number;
  final Answer answer;
  final String Function(LocalizedText) resolve;

  @override
  State<ReviewRow> createState() => _ReviewRowState();
}

class _ReviewRowState extends State<ReviewRow> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final answer = widget.answer;
    final item = answer.item;
    final resolve = widget.resolve;
    final choices = item.choices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _expanded,
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Text(
                      l10n.practiceQuestionNumber(widget.number),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    MarkIcon(correct: answer.isCorrect, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        resolve(item.question.question),
                        maxLines: _expanded ? null : 2,
                        overflow: _expanded ? null : TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Labeled(
                  label: l10n.practiceYourAnswer,
                  children: [
                    for (final (i, c) in choices.indexed)
                      if (c.id == answer.selectedChoiceId)
                        _ChoiceLine(
                          letter: choiceLetter(i),
                          text: resolve(c.text),
                          mark: answer.isCorrect
                              ? ChoiceMark.correct
                              : ChoiceMark.incorrect,
                        ),
                  ],
                ),
                const SizedBox(height: 12),
                _Labeled(
                  label: l10n.practiceCorrectAnswer,
                  children: [
                    for (final (i, c) in choices.indexed)
                      if (item.isAnswer(c.id))
                        _ChoiceLine(
                          letter: choiceLetter(i),
                          text: resolve(c.text),
                          mark: ChoiceMark.correct,
                        ),
                  ],
                ),
                const SizedBox(height: 12),
                _Labeled(
                  label: l10n.practiceExplanation,
                  children: [
                    Text(
                      resolve(item.question.explanation),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 4),
      ...children,
    ],
  );
}

class _ChoiceLine extends StatelessWidget {
  const _ChoiceLine({
    required this.letter,
    required this.text,
    required this.mark,
  });

  final String letter;
  final String text;
  final ChoiceMark mark;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LetterBadge(letter: letter, mark: mark),
      const SizedBox(width: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
        ),
      ),
    ],
  );
}
