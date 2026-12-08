import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../home/home_model.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/home_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/large_text.dart';
import '../home/crown_icon.dart';
import 'section_heading.dart';

/// 章バッジの一覧。獲得済みは緑、未獲得は灰色。保存した学習データから決まる。
class BadgeSection extends ConsumerWidget {
  const BadgeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.profileBadges),
        ref
            .watch(homeModelProvider(lang))
            .when(
              data: (model) => Column(
                children: [
                  for (final chapter in model.chapters)
                    _BadgeRow(chapter: chapter),
                ],
              ),
              loading: () => const SizedBox(
                height: 56,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.loadError,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 8),
        const Divider(),
      ],
    );
  }
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow({required this.chapter});

  final ChapterEntry chapter;

  static const _markSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final earned = chapter.hasBadge;
    final large = isLargeText(context);
    final title = Text(
      l10n.chapterTitle(chapter.number, chapter.title),
      style: TextStyle(
        fontSize: 14,
        color: earned ? AppColors.textPrimary : AppColors.textSecondary,
      ),
    );
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (earned) ...[
          const Icon(Icons.check_circle, size: 20, color: AppColors.done),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            earned ? l10n.badgeEarned : l10n.badgeNotEarned,
            style: TextStyle(
              fontSize: 14,
              fontWeight: earned ? FontWeight.w700 : FontWeight.w400,
              color: earned ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: _markSize,
                height: _markSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: earned ? AppColors.doneTint : AppColors.lockedFill,
                ),
                child: CrownIcon(
                  size: 24,
                  color: earned ? AppColors.done : AppColors.lockedIcon,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [title, status],
                      )
                    : title,
              ),
              if (!large) ...[const SizedBox(width: 8), status],
            ],
          ),
        ),
      ),
    );
  }
}
