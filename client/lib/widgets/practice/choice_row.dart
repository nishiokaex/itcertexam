import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';

/// 解説での選択肢の色分け。出題中はすべて [none]。
enum ChoiceMark { none, correct, incorrect }

/// 表示位置の記号（A、B、…）。
String choiceLetter(int index) => String.fromCharCode(0x41 + index);

/// 選択肢の行。[onTap] が null なら押せない（解説中）。
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.letter,
    required this.text,
    this.mark = ChoiceMark.none,
    this.selected = false,
    this.onTap,
  });

  final String letter;
  final String text;
  final ChoiceMark mark;

  /// 解答済みで、この行を選んだ。
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // 読み上げは、記号と文、解答後は正誤と「あなたの答え」を1つにまとめる。
    final spoken = [
      '$letter. $text',
      ?switch (mark) {
        ChoiceMark.none => null,
        ChoiceMark.correct => l10n.practiceCorrect,
        ChoiceMark.incorrect => l10n.practiceIncorrect,
      },
      if (selected) l10n.practiceYourAnswer,
    ].join(', ');
    final (border, fill) = switch (mark) {
      ChoiceMark.none => (AppColors.choiceBorder, AppColors.background),
      ChoiceMark.correct => (AppColors.done, AppColors.doneTint),
      ChoiceMark.incorrect => (AppColors.incorrect, AppColors.incorrectTint),
    };
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: spoken,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: border,
            width: mark == ChoiceMark.none ? 1 : 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    LetterBadge(letter: letter, mark: mark),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        text,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (mark != ChoiceMark.none) ...[
                      const SizedBox(width: 8),
                      MarkIcon(correct: mark == ChoiceMark.correct),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 丸囲みの選択肢記号。
class LetterBadge extends StatelessWidget {
  const LetterBadge({
    super.key,
    required this.letter,
    this.mark = ChoiceMark.none,
  });

  final String letter;
  final ChoiceMark mark;

  @override
  Widget build(BuildContext context) {
    final color = switch (mark) {
      ChoiceMark.none => AppColors.textSecondary,
      ChoiceMark.correct => AppColors.done,
      ChoiceMark.incorrect => AppColors.incorrect,
    };
    // 記号の文字も端末の文字サイズに従う。丸は文字に合わせて大きくする。
    final size = MediaQuery.textScalerOf(context).scale(28);
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: switch (mark) {
        ChoiceMark.none => letter,
        ChoiceMark.correct => '$letter, ${l10n.practiceCorrect}',
        ChoiceMark.incorrect => '$letter, ${l10n.practiceIncorrect}',
      },
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.background,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.5),
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// 正解の✓と不正解の×。色だけに頼らず、読み上げにも正誤を出す。
class MarkIcon extends StatelessWidget {
  const MarkIcon({super.key, required this.correct, this.size = 24});

  final bool correct;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return correct
        ? Icon(
            Icons.check_circle,
            size: size,
            color: AppColors.done,
            semanticLabel: l10n.practiceCorrect,
          )
        : Icon(
            Icons.cancel,
            size: size,
            color: AppColors.incorrect,
            semanticLabel: l10n.practiceIncorrect,
          );
  }
}
