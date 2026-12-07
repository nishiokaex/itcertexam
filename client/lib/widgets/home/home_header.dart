import 'package:material_ui/material_ui.dart';

import '../../home/home_model.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';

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
              if (model.daysToExam case final days?)
                Text(
                  l10n.daysToExam(days),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        _Stat(
          icon: Icons.local_fire_department,
          color: AppColors.flame,
          value: model.streak,
        ),
        const SizedBox(width: 12),
        _Stat(icon: Icons.diamond, color: AppColors.gem, value: model.gems),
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
  Widget build(BuildContext context) => Row(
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
  );
}
