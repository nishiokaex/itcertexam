import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../progress/progress_rules.dart';
import '../../theme/app_colors.dart';
import 'section_node.dart';

class Legend extends StatelessWidget {
  const Legend({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        _Item(
          icon: const MasteryDots(level: ProgressRules.maxMastery - 1),
          label: l10n.legendMastery,
        ),
        _Item(icon: const ReviewClock(size: 16), label: l10n.legendReview),
        _Item(
          icon: const Icon(Icons.lock, size: 16, color: AppColors.lockedIcon),
          label: l10n.legendLocked,
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label});

  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: icon),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
