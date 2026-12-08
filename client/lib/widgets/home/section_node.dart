import 'package:material_ui/material_ui.dart';

import '../../home/home_model.dart';
import '../../home/node_state.dart';
import '../../l10n/app_localizations.dart';
import '../../practice/practice_session.dart';
import '../../progress/progress_rules.dart';
import '../../screens/practice_screen.dart';
import '../../theme/app_colors.dart';
import 'crown_icon.dart';

class SectionNode extends StatelessWidget {
  const SectionNode({super.key, required this.section});

  static const diameter = 54.0;

  final SectionEntry section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (circle, footer, reviewDue) = switch (section.state) {
      Locked() => (
        _Circle(
          fill: AppColors.lockedFill,
          child: const Icon(Icons.lock, size: 22, color: AppColors.lockedIcon),
        ),
        null,
        false,
      ),
      Recommended() => (
        _Circle(
          fill: AppColors.primary,
          child: _Label(section.label, color: Colors.white),
        ),
        Text(
          l10n.recommended,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        false,
      ),
      Learnable(:final mastery, :final reviewDue) => (
        _Circle(
          border: AppColors.primary,
          child: _Label(section.label, color: AppColors.primary),
        ),
        MasteryDots(level: mastery),
        reviewDue,
      ),
      Mastered(:final reviewDue) => (
        _Circle(
          border: AppColors.done,
          child: const CrownIcon(size: 30, color: AppColors.done),
        ),
        null,
        reviewDue,
      ),
    };

    final locked = section.state is Locked;
    // 読み上げは、節名、習熟度、状態をひとまとめにする。見た目の部品は読ませない。
    final spoken = [
      '${section.label} ${section.title}',
      ...switch (section.state) {
        Locked() => [l10n.legendLocked],
        Recommended() => [l10n.recommended],
        Learnable(:final mastery, :final reviewDue) => [
          l10n.masteryLevel(mastery, ProgressRules.maxMastery),
          if (reviewDue) l10n.legendReview,
        ],
        Mastered(:final reviewDue) => [
          l10n.masteryLevel(ProgressRules.maxMastery, ProgressRules.maxMastery),
          if (reviewDue) l10n.legendReview,
        ],
      },
    ].join(', ');

    return Semantics(
      button: true,
      enabled: !locked,
      label: spoken,
      child: InkWell(
        onTap: locked
            ? null
            : () => PracticeScreen.open(context, SectionTarget(section.id)),
        borderRadius: BorderRadius.circular(12),
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: diameter,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: circle),
                      if (reviewDue)
                        const Positioned(
                          top: -4,
                          right: -6,
                          child: ReviewClock(),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (footer != null) ...[const SizedBox(height: 4), footer],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({
    this.fill = AppColors.background,
    this.border,
    required this.child,
  });

  final Color fill;
  final Color? border;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: border == null ? null : Border.all(color: border!, width: 2),
    ),
    child: Center(child: child),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(6),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    ),
  );
}

/// 習熟度のドット。最大習熟度と同じ数。装飾なので読み上げない（節ノードと凡例が文で伝える）。
class MasteryDots extends StatelessWidget {
  const MasteryDots({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < ProgressRules.maxMastery; i++)
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < level ? AppColors.done : AppColors.emptyDot,
          ),
        ),
    ],
  );
}

/// 復習時期の時計。装飾なので読み上げない。
class ReviewClock extends StatelessWidget {
  const ReviewClock({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.background,
      shape: BoxShape.circle,
    ),
    child: Icon(Icons.schedule, size: size, color: AppColors.review),
  );
}
