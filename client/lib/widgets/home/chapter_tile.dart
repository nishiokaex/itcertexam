import 'package:material_ui/material_ui.dart';

import '../../home/home_model.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'crown_icon.dart';
import 'section_node.dart';

/// 章のアコーディオン。開閉は画面の一時状態なので保存しない。
class ChapterTile extends StatefulWidget {
  const ChapterTile({
    super.key,
    required this.chapter,
    required this.initiallyExpanded,
  });

  final ChapterEntry chapter;
  final bool initiallyExpanded;

  @override
  State<ChapterTile> createState() => _ChapterTileState();
}

class _ChapterTileState extends State<ChapterTile> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chapter = widget.chapter;
    final sections = chapter.sections;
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
                    Expanded(
                      child: Text(
                        l10n.chapterTitle(chapter.number, chapter.title),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      chapter.progressPercent == 0
                          ? l10n.notStarted
                          : l10n.progressPercent(chapter.progressPercent),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (chapter.hasBadge)
                      const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: CrownIcon(size: 22, color: AppColors.done),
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
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: chapter.progressPercent / 100,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: AppColors.done,
                  backgroundColor: AppColors.border,
                ),
                if (!chapter.hasBadge) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.sectionsToBadge(chapter.remainingSections),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                for (var i = 0; i < sections.length; i += 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: SectionNode(section: sections[i])),
                      Expanded(
                        child: i + 1 < sections.length
                            ? SectionNode(section: sections[i + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        const Divider(),
      ],
    );
  }
}
