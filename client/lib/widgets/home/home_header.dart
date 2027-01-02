import 'package:material_ui/material_ui.dart';

import '../../home/home_model.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'exam_switcher.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.model});

  final HomeModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.appTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              ExamSwitcher(examId: model.examId),
              if (model.daysToExam case final days?)
                Text(
                  days == 0 ? l10n.examToday : l10n.daysToExam(days),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _Stat(
          icon: Icons.local_fire_department,
          color: AppColors.flame,
          value: model.streak,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.value});

  final IconData icon;
  final Color color;
  final int value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).streakDays(value),
    excludeSemantics: true,
    child: Row(
      children: [
        Icon(icon, size: 24, color: color),
        const SizedBox(width: 4),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}
