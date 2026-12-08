import 'package:material_ui/material_ui.dart';

import '../../home/home_model.dart';
import '../../l10n/app_localizations.dart';
import '../../practice/practice_session.dart';
import '../../screens/practice_screen.dart';
import '../../theme/app_colors.dart';

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.entry});

  final ContinueEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const white = TextStyle(color: Colors.white);
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () =>
            PracticeScreen.open(context, SectionTarget(entry.section.id)),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.continueLabel,
                      style: white.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${entry.section.label} ${entry.section.title}',
                      style: white.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (entry.reviewQuestionCount > 0)
                      Text(
                        l10n.continueReview(entry.reviewQuestionCount),
                        style: white.copyWith(fontSize: 14),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
